"""商品规格组 API：同商品不同规格共享营养成分表。"""
from typing import List, Optional

from decimal import Decimal

from fastapi import APIRouter, Depends, Query, Request
from sqlalchemy import func, desc
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.i18n import api_message
from app.core.security import get_current_user
from app.core.exceptions import LocalizedHTTPException
from app.models.nutrition import Ingredient
from app.models.product_entity import Product
from app.models.product import ProductRecord
from app.models.unit import Unit
from app.models.product_spec_group import ProductSpecGroup
from app.models.user import User
from app.schemas.product_spec_group import (
    ProductSpecGroupCreate,
    ProductSpecGroupMember,
    ProductSpecGroupNutritionUpdate,
    ProductSpecGroupResponse,
    ProductSpecGroupUpdate,
)
from app.services import product_barcode_service as barcode_svc
from app.services.price_aggregator import record_standard_grams
from app.services.price_region import record_price_in_user_currency
from app.services.proposals import service as proposal_service

router = APIRouter(tags=["商品规格组"])


def _member(db: Session, product: Product) -> ProductSpecGroupMember:
    return ProductSpecGroupMember(
        id=product.id,
        name=product.name,
        barcodes=barcode_svc.barcode_strings_for_product(db, product),
    )


def _to_response(db: Session, group: ProductSpecGroup, with_members: bool = True) -> ProductSpecGroupResponse:
    members = []
    if with_members:
        rows = (
            db.query(Product)
            .filter(
                Product.spec_group_id == group.id,
                Product.is_active == True,  # noqa: E712
            )
            .order_by(Product.created_at.asc(), Product.id.asc())
            .all()
        )
        members = [_member(db, p) for p in rows]
    member_count = (
        len(members)
        if with_members
        else db.query(func.count(Product.id)).filter(
            Product.spec_group_id == group.id,
            Product.is_active == True,  # noqa: E712
        ).scalar()
    )
    return ProductSpecGroupResponse(
        id=group.id,
        name=group.name,
        ingredient_id=group.ingredient_id,
        custom_nutrition_data=group.custom_nutrition_data,
        custom_nutrition_source=group.custom_nutrition_source,
        member_count=member_count or 0,
        members=members,
        created_at=group.created_at,
        updated_at=group.updated_at,
        is_active=group.is_active,
    )


def _active_group(db: Session, group_id: int) -> ProductSpecGroup:
    group = (
        db.query(ProductSpecGroup)
        .filter(
            ProductSpecGroup.id == group_id,
            ProductSpecGroup.is_active == True,  # noqa: E712
        )
        .first()
    )
    if group is None:
        raise LocalizedHTTPException(status_code=404, message="规格组不存在")
    return group


def _check_name(db: Session, ingredient_id: int, name: str, exclude_id: Optional[int] = None) -> None:
    name = (name or "").strip()
    if not name:
        raise LocalizedHTTPException(status_code=400, message="规格组名称不能为空")
    query = db.query(ProductSpecGroup).filter(
        ProductSpecGroup.ingredient_id == ingredient_id,
        ProductSpecGroup.name == name,
        ProductSpecGroup.is_active == True,  # noqa: E712
    )
    if exclude_id is not None:
        query = query.filter(ProductSpecGroup.id != exclude_id)
    if query.first() is not None:
        raise LocalizedHTTPException(status_code=400, message="同原料下已存在同名规格组")


@router.get("/product-spec-groups", response_model=List[ProductSpecGroupResponse])
def list_spec_groups(
    ingredient_id: Optional[int] = Query(None),
    search: Optional[str] = Query(None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    query = db.query(ProductSpecGroup).filter(ProductSpecGroup.is_active == True)  # noqa: E712
    if ingredient_id:
        query = query.filter(ProductSpecGroup.ingredient_id == ingredient_id)
    if search:
        query = query.filter(ProductSpecGroup.name.contains(search))
    groups = query.order_by(ProductSpecGroup.name.asc()).limit(200).all()
    return [_to_response(db, g, with_members=True) for g in groups]


@router.get("/product-spec-groups/{group_id}", response_model=ProductSpecGroupResponse)
def get_spec_group(
    group_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return _to_response(db, _active_group(db, group_id), with_members=True)


@router.post("/product-spec-groups", response_model=ProductSpecGroupResponse)
def create_spec_group(
    payload: ProductSpecGroupCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    from app.services import product_spec_group_service as group_svc

    product = None
    if payload.initial_product_id:
        product = (
            db.query(Product)
            .filter(
                Product.id == payload.initial_product_id,
                Product.is_active == True,  # noqa: E712
            )
            .first()
        )
        if product is None:
            raise LocalizedHTTPException(status_code=404, message="商品不存在")

    ingredient_id = payload.ingredient_id or (product.ingredient_id if product else None)
    name = (payload.name or "").strip() or (product.name if product else "")
    if not ingredient_id:
        raise LocalizedHTTPException(status_code=400, message="需要关联原料")
    if not name:
        raise LocalizedHTTPException(status_code=400, message="规格组名称不能为空")

    ingredient = (
        db.query(Ingredient)
        .filter(Ingredient.id == ingredient_id, Ingredient.is_active == True)  # noqa: E712
        .first()
    )
    if ingredient is None:
        raise LocalizedHTTPException(status_code=404, message="原料不存在")
    _check_name(db, ingredient_id, name)

    group = ProductSpecGroup(
        name=name,
        ingredient_id=ingredient_id,
        custom_nutrition_source=None,
        created_by=current_user.id,
        updated_by=current_user.id,
    )
    db.add(group)
    db.flush()

    if product is not None:
        # 从已有商品创建：首次入组会把该商品营养搬入组并留下快照
        group_svc.attach_product(db, product, group.id, current_user.id)

    db.commit()
    db.refresh(group)
    return _to_response(db, group, with_members=True)


@router.put("/product-spec-groups/{group_id}")
def update_spec_group(
    group_id: int,
    payload: ProductSpecGroupUpdate,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    group = _active_group(db, group_id)
    data = payload.model_dump(exclude_unset=True)
    if "name" in data and data["name"] is not None:
        data["name"] = data["name"].strip()
        _check_name(db, group.ingredient_id, data["name"], exclude_id=group.id)
    data["updated_by"] = current_user.id

    if not current_user.is_admin:
        p = proposal_service.submit(
            db, entity_type="product_spec_group", entity_id=group.id,
            action="update", payload=data, proposer=current_user,
        )
        db.commit()
        if p.status == "applied":
            db.refresh(group)
            return _to_response(db, group)
        return {
            "message": api_message(request, "规格组修改已提交，待管理员审核"),
            "proposal_id": p.id,
            "status": p.status,
        }

    proposal_service.apply_as_admin(
        db, entity_type="product_spec_group", entity_id=group.id,
        action="update", payload=data, admin=current_user,
    )
    db.commit()
    db.refresh(group)
    return _to_response(db, group)


@router.delete("/product-spec-groups/{group_id}")
def delete_spec_group(
    group_id: int,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    group = _active_group(db, group_id)
    payload = {"updated_by": current_user.id}
    if not current_user.is_admin:
        p = proposal_service.submit(
            db, entity_type="product_spec_group", entity_id=group.id,
            action="delete", payload=payload, proposer=current_user,
        )
        db.commit()
        if p.status == "applied":
            return {"message": api_message(request, "规格组已删除")}
        return {
            "message": api_message(request, "规格组删除已提交，待管理员审核"),
            "proposal_id": p.id,
            "status": p.status,
        }

    proposal_service.apply_as_admin(
        db, entity_type="product_spec_group", entity_id=group.id,
        action="delete", payload=payload, admin=current_user,
    )
    db.commit()
    return {"message": api_message(request, "规格组已删除")}


@router.get("/product-spec-groups/{group_id}/nutrition")
def get_spec_group_nutrition(
    group_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    group = _active_group(db, group_id)
    member_count = (
        db.query(Product)
        .filter(
            Product.spec_group_id == group.id,
            Product.is_active == True,  # noqa: E712
        )
        .count()
    )
    return {
        "spec_group_id": group.id,
        "spec_group_name": group.name,
        "custom_nutrition_data": group.custom_nutrition_data,
        "custom_nutrition_source": group.custom_nutrition_source,
        "member_count": member_count,
    }


@router.put("/product-spec-groups/{group_id}/nutrition")
def update_spec_group_nutrition(
    group_id: int,
    payload: ProductSpecGroupNutritionUpdate,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    group = _active_group(db, group_id)
    nutrition = payload.custom_nutrition_data
    data = {
        "custom_nutrition_data": nutrition,
        "custom_nutrition_source": "custom" if nutrition else None,
        "updated_by": current_user.id,
    }

    if current_user.is_admin:
        proposal_service.apply_as_admin(
            db, entity_type="product_spec_group_nutrition", entity_id=group.id,
            action="update", payload=data, admin=current_user,
        )
        db.commit()
        return {
            "message": api_message(request, "共享营养数据已更新"),
            "custom_nutrition_data": nutrition,
        }

    policy = "manual" if group.custom_nutrition_data else "auto_approve"
    p = proposal_service.submit(
        db, entity_type="product_spec_group_nutrition", entity_id=group.id,
        action="update", payload=data, proposer=current_user,
        policy_override=policy,
    )
    db.commit()
    if p.status == "applied":
        return {
            "message": api_message(request, "共享营养数据已更新"),
            "custom_nutrition_data": nutrition,
        }
    return {
        "message": api_message(request, "共享营养修改已提交，待管理员审核"),
        "proposal_id": p.id,
        "status": p.status,
    }


@router.get("/product-spec-groups/{group_id}/value-comparison")
def spec_group_value_comparison(
    group_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """组内规格按最新价折算每 kg / 每 L，标出最划算的规格。"""
    group = _active_group(db, group_id)
    members = (
        db.query(Product)
        .filter(
            Product.spec_group_id == group.id,
            Product.is_active == True,  # noqa: E712
        )
        .order_by(Product.created_at.asc(), Product.id.asc())
        .all()
    )
    rows = []
    for product in members:
        record = (
            db.query(ProductRecord)
            .filter(
                ProductRecord.product_id == product.id,
                ProductRecord.is_active == True,  # noqa: E712
            )
            .order_by(desc(ProductRecord.recorded_at), desc(ProductRecord.id))
            .first()
        )
        item = {
            "product_id": product.id,
            "name": product.name,
            "barcodes": barcode_svc.barcode_strings_for_product(db, product),
            "latest_price": None,
            "package_amount": None,
            "package_unit": None,
            "unit_price": None,
            "unit_label": None,
            "comparable": False,
            "reason": None,
            "is_best": False,
        }
        if record is None:
            item["reason"] = "no_price"
            rows.append(item)
            continue

        price = float(record_price_in_user_currency(record))
        unit = db.query(Unit).get(record.standard_unit_id) if record.standard_unit_id else None
        unit_type = unit.unit_type if unit is not None else "mass"
        item["latest_price"] = price

        if unit_type == "volume" and unit is not None and record.standard_quantity:
            from app.services.unit_conversion_service import UnitConversionService
            liters = UnitConversionService(db).convert(
                Decimal(str(record.standard_quantity)),
                unit.abbreviation or "ml",
                "L",
                entity_type="product",
                entity_id=product.id,
            )
            if liters and liters[0] and float(liters[0]) > 0:
                amount = float(liters[0])
                item.update(
                    package_amount=amount,
                    package_unit="L",
                    unit_price=price / amount,
                    unit_label="元/L",
                    comparable=True,
                )
        elif unit_type == "count":
            item["reason"] = "count_unit"
        else:
            grams = record_standard_grams(
                db, record.standard_quantity, record.standard_unit_id, product.id
            )
            if grams > 0:
                kg = grams / 1000.0
                item.update(
                    package_amount=kg,
                    package_unit="kg",
                    unit_price=price / kg,
                    unit_label="元/kg",
                    comparable=True,
                )
        if not item["comparable"] and item["reason"] is None:
            item["reason"] = "not_convertible"
        rows.append(item)

    comparable = [row for row in rows if row["comparable"] and row["unit_price"] is not None]
    if comparable:
        best = min(comparable, key=lambda row: row["unit_price"])
        for row in rows:
            row["is_best"] = row["product_id"] == best["product_id"]
    for row in rows:
        if row["unit_price"] is not None:
            row["unit_price"] = round(row["unit_price"], 4)

    return {
        "group_id": group.id,
        "group_name": group.name,
        "members": rows,
        "best_product_id": next((r["product_id"] for r in rows if r["is_best"]), None),
    }
