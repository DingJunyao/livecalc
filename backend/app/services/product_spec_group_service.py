"""商品规格组成员关系维护：校验同原料、加入/退出时搬运与恢复营养。"""
from typing import List, Optional

from sqlalchemy.orm import Session

from app.core.exceptions import LocalizedHTTPException
from app.models.product_entity import Product
from app.models.product_spec_group import ProductSpecGroup


def get_active_group(db: Session, group_id: int) -> ProductSpecGroup:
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


def validate_group_for_product(db: Session, product: Product, group_id: int) -> ProductSpecGroup:
    group = get_active_group(db, group_id)
    if group.ingredient_id != product.ingredient_id:
        raise LocalizedHTTPException(status_code=400, message="规格组成员必须属于同一原料")
    return group


def _snapshot_product(product: Product) -> dict:
    return {
        "spec_group_id": product.spec_group_id,
        "custom_nutrition_data": product.custom_nutrition_data,
        "custom_nutrition_source": product.custom_nutrition_source,
        "pre_group_custom_nutrition_data": product.pre_group_custom_nutrition_data,
        "pre_group_custom_nutrition_source": product.pre_group_custom_nutrition_source,
    }


def _restore_snapshot(product: Product, restore: dict) -> None:
    product.spec_group_id = restore.get("spec_group_id")
    product.custom_nutrition_data = restore.get("custom_nutrition_data")
    product.custom_nutrition_source = restore.get("custom_nutrition_source")
    product.pre_group_custom_nutrition_data = restore.get("pre_group_custom_nutrition_data")
    product.pre_group_custom_nutrition_source = restore.get("pre_group_custom_nutrition_source")


def _clear_group_fields(product: Product) -> None:
    product.spec_group_id = None
    product.pre_group_custom_nutrition_data = None
    product.pre_group_custom_nutrition_source = None


def detach_product(db: Session, product: Product, group: Optional[ProductSpecGroup]) -> dict:
    """退出规格组：商品自己填过营养则保留；否则恢复入组快照；再否则派发组营养。"""
    restore = _snapshot_product(product)
    if not product.custom_nutrition_data:
        snapshot_data = product.pre_group_custom_nutrition_data
        if snapshot_data is not None:
            product.custom_nutrition_data = snapshot_data
            product.custom_nutrition_source = product.pre_group_custom_nutrition_source
        elif group is not None and group.custom_nutrition_data:
            product.custom_nutrition_data = group.custom_nutrition_data
            product.custom_nutrition_source = group.custom_nutrition_source or "spec_group"
    _clear_group_fields(product)
    db.flush()
    return restore


def attach_product(
    db: Session,
    product: Product,
    group_id: Optional[int],
    user_id: Optional[int] = None,
) -> dict:
    """设置商品规格组；返回 revert 所需的旧状态。

    加入组时：
    - 若组还没有共享营养、而商品有独立营养，则把商品营养搬入组并清空商品覆盖；
    - 若组已有共享营养，保留商品的独立覆盖；
    - 首次入组时把商品当时的营养记入 pre_group 快照，供解散时恢复。
    """
    restore = _snapshot_product(product)
    old_group_id = product.spec_group_id
    old_group = getattr(product, "spec_group", None)

    if group_id is None:
        if old_group_id:
            detach_product(db, product, old_group)
        else:
            _clear_group_fields(product)
        if user_id is not None:
            product.updated_by = user_id
        return restore

    group = validate_group_for_product(db, product, group_id)

    # 切换到另一个组：先按旧组规则退出（恢复快照或派发旧组营养）
    if old_group_id and old_group_id != group.id:
        detach_product(db, product, old_group)

    # 首次入组：保存商品自身营养快照
    if product.pre_group_custom_nutrition_data is None and product.custom_nutrition_data:
        product.pre_group_custom_nutrition_data = product.custom_nutrition_data
        product.pre_group_custom_nutrition_source = product.custom_nutrition_source

    product.spec_group_id = group.id
    if user_id is not None:
        product.updated_by = user_id

    if not group.custom_nutrition_data and product.custom_nutrition_data:
        restore["_moved_group_id"] = group.id
        restore["_moved_group_old_data"] = group.custom_nutrition_data
        restore["_moved_group_old_source"] = group.custom_nutrition_source
        group.custom_nutrition_data = product.custom_nutrition_data
        group.custom_nutrition_source = product.custom_nutrition_source or "custom"
        group.updated_by = user_id
        product.custom_nutrition_data = None
        product.custom_nutrition_source = None
    db.flush()
    return restore


def revert_attach(db: Session, product: Product, restore: dict) -> None:
    _restore_snapshot(product, restore)
    moved_group_id = restore.get("_moved_group_id")
    if moved_group_id:
        group = db.query(ProductSpecGroup).get(moved_group_id)
        if group is not None:
            group.custom_nutrition_data = restore.get("_moved_group_old_data")
            group.custom_nutrition_source = restore.get("_moved_group_old_source")
            group.updated_by = product.updated_by
    db.flush()


def dissolve_group(db: Session, group: ProductSpecGroup, user_id: Optional[int] = None) -> List[dict]:
    """解散规格组：成员按“保留自身 > 恢复快照 > 派发组营养”处理，然后软删组。"""
    members = (
        db.query(Product)
        .filter(
            Product.spec_group_id == group.id,
            Product.is_active == True,  # noqa: E712
        )
        .all()
    )
    member_snapshots = []
    for product in members:
        snap = detach_product(db, product, group)
        snap["_product_id"] = product.id
        if user_id is not None:
            product.updated_by = user_id
        member_snapshots.append(snap)
    group.is_active = False
    group.updated_by = user_id
    db.flush()
    return member_snapshots


def revert_dissolve(
    db: Session,
    group: ProductSpecGroup,
    member_snapshots: List[dict],
    group_snapshot: dict,
) -> None:
    group.is_active = True
    for key in ("name", "ingredient_id", "custom_nutrition_data", "custom_nutrition_source"):
        if key in group_snapshot:
            setattr(group, key, group_snapshot[key])
    for snap in member_snapshots:
        product = db.query(Product).get(snap.get("_product_id"))
        if product is not None:
            _restore_snapshot(product, snap)
    db.flush()
