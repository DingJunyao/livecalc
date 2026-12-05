from datetime import datetime
from typing import List, Optional

from pydantic import BaseModel, Field

from app.utils.datetime_utils import TimeZoneAwareModel


class ProductSpecGroupBase(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=200)
    ingredient_id: Optional[int] = None


class ProductSpecGroupCreate(ProductSpecGroupBase):
    initial_product_id: Optional[int] = Field(
        default=None, description="从已有商品创建：自动带名称/原料并继承其营养"
    )


class ProductSpecGroupUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=200)


class ProductSpecGroupMember(BaseModel):
    id: int
    name: str
    barcodes: List[str] = Field(default_factory=list)

    class Config:
        from_attributes = True


class ProductSpecGroupResponse(TimeZoneAwareModel, ProductSpecGroupBase):
    id: int
    custom_nutrition_data: Optional[dict] = None
    custom_nutrition_source: Optional[str] = None
    member_count: int = 0
    members: List[ProductSpecGroupMember] = Field(default_factory=list)
    created_at: datetime
    updated_at: Optional[datetime]
    is_active: bool

    class Config:
        from_attributes = True


class ProductSpecGroupNutritionUpdate(BaseModel):
    custom_nutrition_data: Optional[dict] = None
