"""多条码 + 商品规格组 + 相似商品 的接口回归。"""
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.models.nutrition import Ingredient
from app.models.product_barcode import ProductBarcode
from app.models.product_entity import Product
from app.models.product_spec_group import ProductSpecGroup
from app.models.product import ProductRecord
from app.models.unit import Unit
from app.services.proposals.bootstrap import register_all

client = TestClient(app)


@pytest.fixture(autouse=True)
def _setup():
    register_all()


@pytest.fixture()
def seed(db_session, as_admin):
    ing = Ingredient(name="条码规格组测试原料", is_active=True)
    db_session.add(ing)
    db_session.flush()
    product = Product(name="测试酱油 500mL", ingredient_id=ing.id, is_active=True)
    db_session.add(product)
    db_session.commit()
    yield ing, product
    product_ids = [row.id for row in db_session.query(Product).filter(Product.ingredient_id == ing.id).all()]
    if product_ids:
        db_session.query(ProductRecord).filter(
            ProductRecord.product_id.in_(product_ids)
        ).delete(synchronize_session=False)
        db_session.query(ProductBarcode).filter(
            ProductBarcode.product_id.in_(product_ids)
        ).delete(synchronize_session=False)
    db_session.query(ProductSpecGroup).filter(ProductSpecGroup.ingredient_id == ing.id).delete()
    db_session.query(Product).filter(Product.ingredient_id == ing.id).delete()
    db_session.query(Unit).filter(Unit.name == "比较测试克").delete()
    db_session.query(Ingredient).filter(Ingredient.id == ing.id).delete()
    db_session.commit()


def test_add_multiple_barcodes_and_list(seed):
    ing, product = seed
    r1 = client.post(
        f"/api/v1/products/entity/{product.id}/barcodes",
        json={"barcode": "6900000000001", "barcode_type": "gtin"},
    )
    assert r1.status_code == 200, r1.text
    r2 = client.post(
        f"/api/v1/products/entity/{product.id}/barcodes",
        json={"barcode": "6900000000002", "barcode_type": "internal"},
    )
    assert r2.status_code == 200, r2.text

    detail = client.get(f"/api/v1/products/entity/{product.id}")
    assert detail.status_code == 200, detail.text
    body = detail.json()
    assert "6900000000001" in body["barcodes"]
    assert "6900000000002" in body["barcodes"]
    assert body["barcode"] in body["barcodes"]


def test_duplicate_barcode_rejected_then_reactivated_after_delete(seed):
    ing, product = seed
    client.post(f"/api/v1/products/entity/{product.id}/barcodes", json={"barcode": "6900000000010"})
    dup = client.post(f"/api/v1/products/entity/{product.id}/barcodes", json={"barcode": "6900000000010"})
    assert dup.status_code == 400

    rows = client.get(f"/api/v1/products/entity/{product.id}/barcodes").json()
    row = next(item for item in rows if item["barcode"] == "6900000000010")
    assert client.delete(f"/api/v1/products/entity/barcodes/{row['id']}").status_code == 200
    again = client.post(f"/api/v1/products/entity/{product.id}/barcodes", json={"barcode": "6900000000010"})
    assert again.status_code == 200, again.text


def test_create_product_with_spec_group_and_nutrition_precedence(seed):
    ing, product = seed
    group = client.post(
        "/api/v1/product-spec-groups",
        json={"name": "测试酱油", "ingredient_id": ing.id, "initial_product_id": product.id},
    )
    assert group.status_code == 200, group.text
    group_id = group.json()["id"]

    listing = client.get("/api/v1/product-spec-groups", params={"ingredient_id": ing.id})
    assert listing.status_code == 200, listing.text
    listed = listing.json()
    assert any(item["id"] == group_id and item["member_count"] == 1 and item["members"] for item in listed)

    # 组共享营养
    shared = {
        "all_nutrients": {
            "energy": {"value": 88, "unit": "kcal"},
            "protein": {"value": 5.5, "unit": "g"},
        }
    }
    resp = client.put(
        f"/api/v1/product-spec-groups/{group_id}/nutrition",
        json={"custom_nutrition_data": shared},
    )
    assert resp.status_code == 200, resp.text

    nutrition = client.get(f"/api/v1/products/entity/{product.id}/nutrition").json()
    assert nutrition["source"] == "spec_group"
    assert nutrition["spec_group_name"] == "测试酱油"
    assert nutrition["nutrition"]["all_nutrients"]["energy"]["value"] == 88


def test_similar_products_matches_barcode_and_name(seed):
    ing, product = seed
    client.post(f"/api/v1/products/entity/{product.id}/barcodes", json={"barcode": "6900000000020"})

    by_code = client.get("/api/v1/products/similar", params={"barcode": "6900000000020"}).json()
    assert by_code and by_code[0]["id"] == product.id

    by_name = client.get(
        "/api/v1/products/similar",
        params={"name": "测试酱油 1L", "ingredient_id": ing.id},
    ).json()
    assert any(item["id"] == product.id for item in by_name)


def test_similar_products_offers_append_barcode_for_unowned_code(seed):
    """扫码未命中后新建：带条码查相似，名下没有该条码的商品提供 append_barcode。"""
    ing, product = seed
    client.post(f"/api/v1/products/entity/{product.id}/barcodes", json={"barcode": "6900000000021"})

    rows = client.get(
        "/api/v1/products/similar",
        params={"name": "测试酱油 500mL", "barcode": "6900000000099"},
    ).json()
    assert rows and rows[0]["id"] == product.id
    assert "append_barcode" in rows[0]["actions"]
    assert "use_existing" not in rows[0]["actions"]

    # 条码已属于该商品 → 直接使用，不再提供追加
    owned = client.get("/api/v1/products/similar", params={"barcode": "6900000000021"}).json()
    assert owned[0]["actions"] == ["use_existing", "open"]

    # 不带条码查询时没有追加动作
    by_name = client.get("/api/v1/products/similar", params={"name": "测试酱油 500mL"}).json()
    assert by_name
    assert all("append_barcode" not in item["actions"] for item in by_name)

def test_create_group_from_product_and_dissolve_restores_nutrition(seed, db_session):
    ing, product = seed
    product.custom_nutrition_data = {
        "all_nutrients": {"energy": {"value": 100, "unit": "kcal"}},
        "core_nutrients": {"energy": {"value": 100, "unit": "kcal"}},
    }
    product.custom_nutrition_source = "custom"
    db_session.commit()

    created = client.post(
        "/api/v1/product-spec-groups",
        json={"initial_product_id": product.id},
    )
    assert created.status_code == 200, created.text
    group = created.json()
    assert group["name"] == product.name
    assert group["custom_nutrition_data"]["all_nutrients"]["energy"]["value"] == 100

    db_session.expire_all()
    p = db_session.query(Product).get(product.id)
    assert p.spec_group_id == group["id"]
    assert p.custom_nutrition_data is None
    assert p.pre_group_custom_nutrition_data is not None

    detail = client.get(f"/api/v1/products/entity/{product.id}").json()
    assert detail["spec_group_name"] == group["name"]
    assert [m["id"] for m in detail["spec_group_members"]] == [product.id]

    deleted = client.delete(f"/api/v1/product-spec-groups/{group['id']}")
    assert deleted.status_code == 200, deleted.text
    db_session.expire_all()
    p = db_session.query(Product).get(product.id)
    assert p.spec_group_id is None
    assert p.custom_nutrition_data["all_nutrients"]["energy"]["value"] == 100


def test_spec_group_value_comparison_marks_best(seed, db_session):
    ing, product = seed
    gram = Unit(name="比较测试克", abbreviation="gtest", unit_type="mass", si_factor=1)
    db_session.add(gram)
    db_session.flush()

    second = Product(name="测试酱油 1L", ingredient_id=ing.id, is_active=True)
    db_session.add(second)
    db_session.flush()
    group = client.post(
        "/api/v1/product-spec-groups",
        json={"name": "测试酱油组", "ingredient_id": ing.id, "initial_product_id": product.id},
    ).json()
    client.put(f"/api/v1/products/entity/{second.id}", json={"spec_group_id": group["id"]})

    db_session.add_all([
        ProductRecord(
            user_id=1, product_id=product.id, product_name=product.name,
            price=8, original_quantity=500, original_unit_id=gram.id,
            standard_quantity=500, standard_unit_id=gram.id, is_active=True,
        ),
        ProductRecord(
            user_id=1, product_id=second.id, product_name=second.name,
            price=20, original_quantity=1000, original_unit_id=gram.id,
            standard_quantity=1000, standard_unit_id=gram.id, is_active=True,
        ),
    ])
    db_session.commit()

    resp = client.get(f"/api/v1/product-spec-groups/{group['id']}/value-comparison")
    assert resp.status_code == 200, resp.text
    data = resp.json()
    assert data["best_product_id"] == product.id
    best = next(row for row in data["members"] if row["product_id"] == product.id)
    assert best["unit_price"] == 16.0
    assert best["unit_label"] == "元/kg"

def test_product_merge_moves_barcodes(seed, db_session):
    ing, source = seed
    target = Product(name="测试酱油 1L（目标）", ingredient_id=ing.id, is_active=True)
    db_session.add(target)
    db_session.commit()

    client.post(f"/api/v1/products/entity/{source.id}/barcodes", json={"barcode": "6900000000301"})
    client.post(f"/api/v1/products/entity/{target.id}/barcodes", json={"barcode": "6900000000302"})

    merged = client.post(f"/api/v1/products/entity/{source.id}/merge-into/{target.id}")
    assert merged.status_code == 200, merged.text

    detail = client.get(f"/api/v1/products/entity/{target.id}").json()
    assert "6900000000301" in detail["barcodes"]
    assert "6900000000302" in detail["barcodes"]
    db_session.expire_all()
    assert db_session.query(Product).get(source.id).is_active is False

def test_update_spec_group_name(seed):
    ing, product = seed
    group = client.post(
        "/api/v1/product-spec-groups",
        json={"name": "旧组名", "ingredient_id": ing.id, "initial_product_id": product.id},
    ).json()
    resp = client.put(f"/api/v1/product-spec-groups/{group['id']}", json={"name": "新组名"})
    assert resp.status_code == 200, resp.text
    listed = client.get("/api/v1/product-spec-groups", params={"ingredient_id": ing.id}).json()
    assert any(item["id"] == group["id"] and item["name"] == "新组名" for item in listed)


# ==================== 商品规格字段（spec_amount / spec_unit_id） ====================

@pytest.fixture()
def spec_unit(db_session):
    unit = Unit(name="规格测试克", abbreviation="specg", unit_type="mass", si_factor=1)
    db_session.add(unit)
    db_session.commit()
    yield unit
    db_session.query(Unit).filter(Unit.name == "规格测试克").delete()
    db_session.commit()


def test_create_product_with_spec_fields_returns_unit_name(seed, spec_unit):
    ing, _ = seed
    created = client.post(
        "/api/v1/products/entity",
        json={
            "name": "有机菠菜 300g",
            "ingredient_id": ing.id,
            "spec_amount": 300,
            "spec_unit_id": spec_unit.id,
        },
    )
    assert created.status_code == 200, created.text
    body = created.json()
    assert float(body["spec_amount"]) == 300.0
    assert body["spec_unit_id"] == spec_unit.id
    assert body["spec_unit_name"] == "规格测试克"

    listed = client.get("/api/v1/products/entity", params={"search": "有机菠菜"}).json()
    row = next(item for item in listed["items"] if item["id"] == body["id"])
    assert float(row["spec_amount"]) == 300.0
    assert row["spec_unit_name"] == "规格测试克"

    detail = client.get(f"/api/v1/products/entity/{body['id']}").json()
    assert detail["spec_unit_name"] == "规格测试克"


def test_update_spec_pair_normalization(seed, spec_unit):
    """数量/单位成对语义：缺一半整体置空，成对则生效。"""
    ing, product = seed

    # 只传数量、库里无单位 → 整体置空
    r = client.put(f"/api/v1/products/entity/{product.id}", json={"spec_amount": 500})
    assert r.status_code == 200, r.text
    assert r.json()["spec_amount"] is None
    assert r.json()["spec_unit_id"] is None

    # 数量 + 单位一起 → 生效
    r = client.put(
        f"/api/v1/products/entity/{product.id}",
        json={"spec_amount": 300, "spec_unit_id": spec_unit.id},
    )
    assert r.status_code == 200, r.text
    assert float(r.json()["spec_amount"]) == 300.0
    assert r.json()["spec_unit_name"] == "规格测试克"

    # 只清数量 → 成对置空（连带清单位）
    r = client.put(f"/api/v1/products/entity/{product.id}", json={"spec_amount": None})
    assert r.status_code == 200, r.text
    assert r.json()["spec_unit_id"] is None


def test_update_spec_rejects_unknown_or_wrong_type_unit(seed, db_session):
    ing, product = seed
    volume = Unit(name="规格测试毫升", abbreviation="specml", unit_type="volume", si_factor=0.001)
    db_session.add(volume)
    db_session.commit()

    r = client.put(
        f"/api/v1/products/entity/{product.id}",
        json={"spec_amount": 300, "spec_unit_id": 999999},
    )
    assert r.status_code == 400

    # volume 类型是允许的（规格可以是 mL）
    r = client.put(
        f"/api/v1/products/entity/{product.id}",
        json={"spec_amount": 250, "spec_unit_id": volume.id},
    )
    assert r.status_code == 200, r.text
    assert r.json()["spec_unit_name"] == "规格测试毫升"
    db_session.query(Unit).filter(Unit.name == "规格测试毫升").delete()
    db_session.commit()
