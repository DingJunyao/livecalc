"""商品营养解析：商品独立营养 > 规格组共享营养 > 原料营养。

所有需要“商品自己的营养覆盖值”的地方都走这里，避免各处直接读
Product.custom_nutrition_data 而漏掉规格组。
"""
from typing import Optional, Tuple

from sqlalchemy.orm import Session

from app.models.product_entity import Product
from app.models.product_spec_group import ProductSpecGroup


PRODUCT = "product"
SPEC_GROUP = "spec_group"
INGREDIENT = "ingredient"


def resolve_product_own_nutrition(product: Product) -> Tuple[Optional[dict], str]:
    """返回（商品/组层营养数据, 来源）。没有覆盖时来源为 ingredient。"""
    if getattr(product, "custom_nutrition_data", None):
        return product.custom_nutrition_data, PRODUCT
    group = getattr(product, "spec_group", None)
    if group is not None and getattr(group, "custom_nutrition_data", None):
        return group.custom_nutrition_data, SPEC_GROUP
    return None, INGREDIENT


def resolve_product_nutrition_scope(db: Session, product: Product) -> dict:
    """给详情/编辑器用的来源信息。"""
    data, source = resolve_product_own_nutrition(product)
    group = getattr(product, "spec_group", None)
    return {
        "custom_nutrition_data": data,
        "source": source,
        "product_custom_nutrition_data": product.custom_nutrition_data,
        "has_product_override": bool(product.custom_nutrition_data),
        "spec_group_id": getattr(product, "spec_group_id", None),
        "spec_group_name": group.name if group is not None else None,
    }


def get_spec_group(db: Session, group_id: Optional[int]) -> Optional[ProductSpecGroup]:
    if not group_id:
        return None
    return (
        db.query(ProductSpecGroup)
        .filter(ProductSpecGroup.id == group_id, ProductSpecGroup.is_active.is_(True))
        .first()
    )
