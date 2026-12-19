from pydantic import BaseModel, Field, field_validator
from typing import Optional, List
from datetime import datetime
from app.utils.database_helpers import validate_tags
from app.utils.datetime_utils import TimeZoneAwareModel


class ProductBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=200)
    barcode: Optional[str] = Field(None, max_length=50)
    image_url: Optional[str] = Field(None, max_length=500)
    ingredient_id: int
    price_weight: int = Field(default=50, ge=0, le=100, description="原料加权平均权重（0-100，默认等权）")
    spec_amount: Optional[float] = Field(None, gt=0, description="规格数量（净含量/包装量），与 spec_unit_id 成对")
    spec_unit_id: Optional[int] = Field(None, description="规格单位（mass/volume/count）")
    tags: List[str] = Field(default_factory=list)
    aliases: List[str] = Field(default_factory=list, description="别名列表")

    @field_validator('barcode', 'image_url')
    @classmethod
    def empty_str_to_none(cls, v: Optional[str]) -> Optional[str]:
        """将空字符串转为 None，避免 UNIQUE 约束冲突"""
        if v is not None and v.strip() == '':
            return None
        return v

    @field_validator('tags')
    @classmethod
    def validate_tags_list(cls, v):
        return validate_tags(v) if v else []

    @field_validator('aliases', mode='before')
    @classmethod
    def none_aliases_to_empty(cls, v):
        """将 None 转为空列表，处理数据库中 NULL 值"""
        if v is None:
            return []
        return v


class ProductCreate(ProductBase):
    # 新客户端一次可提交多个条码；barcode 仍保留为主条码兼容字段
    barcodes: Optional[List[str]] = Field(default=None, description="商品条码列表")
    spec_group_id: Optional[int] = Field(default=None, description="所属商品规格组")
    spec_group_name: Optional[str] = Field(default=None, max_length=200, description="新建规格组名称")


class ProductUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=200)
    barcode: Optional[str] = Field(None, max_length=50)
    image_url: Optional[str] = Field(None, max_length=500)
    ingredient_id: Optional[int] = None
    price_weight: Optional[int] = Field(None, ge=0, le=100, description="全局价格权重（仅管理员可改）")
    tags: Optional[List[str]] = None
    aliases: Optional[List[str]] = None
    spec_amount: Optional[float] = Field(None, gt=0, description="规格数量，与 spec_unit_id 成对")
    spec_unit_id: Optional[int] = None
    spec_group_id: Optional[int] = None


class ProductResponse(TimeZoneAwareModel, ProductBase):
    id: int
    ingredient_name: Optional[str] = None
    barcodes: List[str] = Field(default_factory=list)
    spec_unit_name: Optional[str] = None
    spec_group_id: Optional[int] = None
    spec_group_name: Optional[str] = None
    created_at: datetime
    updated_at: Optional[datetime]
    is_active: bool

    class Config:
        from_attributes = True


class ProductWithDetails(ProductResponse):
    ingredient_name: Optional[str] = None
    barcode_details: List["ProductBarcodeResponse"] = Field(default_factory=list)
    spec_group_members: List[dict] = Field(default_factory=list)
    latest_price: Optional[float] = None
    latest_price_unit: Optional[str] = None
    latest_price_date: Optional[datetime] = None
    pending_proposal: Optional[dict] = None


# ==================== 条码相关 Schema ====================

class ProductBarcodeBase(BaseModel):
    barcode: str = Field(..., min_length=1, max_length=50)
    barcode_type: str = Field(default="internal", max_length=20)
    is_primary: bool = False


class ProductBarcodeCreate(ProductBarcodeBase):
    # 兼容旧客户端；实际商品 id 以路径参数为准
    product_id: Optional[int] = None


class ProductBarcodeUpdate(BaseModel):
    barcode: Optional[str] = Field(None, min_length=1, max_length=50)
    barcode_type: Optional[str] = Field(None, max_length=20)
    is_primary: Optional[bool] = None
    is_active: Optional[bool] = None


class ProductBarcodeResponse(TimeZoneAwareModel, ProductBarcodeBase):
    id: int
    product_id: int
    is_active: bool
    created_at: datetime
    updated_at: Optional[datetime]

    class Config:
        from_attributes = True


ProductWithDetails.model_rebuild()


# ==================== 导入别名相关 Schema ====================

class ImportAliasRequest(BaseModel):
    name: str = Field(..., min_length=1, description="要添加的别名")
