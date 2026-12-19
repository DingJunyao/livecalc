from sqlalchemy import Column, Integer, String, ForeignKey, JSON, Numeric
from sqlalchemy.orm import relationship
from app.core.base_model import AuditMixin
from app.core.database import Base


class Product(Base, AuditMixin):
    """商品实体 - 代表可在商店购买的具体商品"""
    __tablename__ = "products"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(200), nullable=False, index=True)
    brand = Column(String(100))
    barcode = Column(String(50), unique=True)
    image_url = Column(String(500))
    ingredient_id = Column(Integer, ForeignKey("ingredients.id"), nullable=False, index=True)
    # 规格（净含量/包装量）：如 300g、500mL、3袋。新建时从名称解析预填，也可手动维护；
    # 记价表单默认数量优先取它（无规格时按「1 个记价偏好单位」折算，见记价预填规则）
    spec_amount = Column(Numeric(10, 3), nullable=True)
    spec_unit_id = Column(Integer, ForeignKey("units.id", ondelete="SET NULL"), nullable=True)
    spec_group_id = Column(
        Integer,
        ForeignKey("product_spec_groups.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    tags = Column(String(500))  # JSON 字符串存储标签列表
    aliases = Column(JSON)  # 别名列表，如 ["番茄", "西红柿"]

    # 自定义营养数据（可选，优先级高于食材的营养数据）
    # 格式同 NutritionData.nutrition_data
    custom_nutrition_data = Column(JSON, nullable=True)
    custom_nutrition_source = Column(String(50), default="custom")  # custom, ai_match

    # 加入规格组前的商品自身营养快照：解散/退出组时优先恢复；为空则派发组营养
    pre_group_custom_nutrition_data = Column(JSON, nullable=True)
    pre_group_custom_nutrition_source = Column(String(50), nullable=True)

    # 价格权重 0-100，参与原料加权平均（默认 50 等权）；仅管理员可改
    price_weight = Column(Integer, nullable=False, default=50)

    # 关系
    ingredient = relationship("Ingredient", back_populates="products")
    spec_group = relationship("ProductSpecGroup", back_populates="products")
    price_records = relationship("ProductRecord", back_populates="product")
    barcodes = relationship("ProductBarcode", back_populates="product", cascade="all, delete-orphan", lazy="dynamic")

    @property
    def primary_barcode(self):
        """获取主条码"""
        from app.models.product_barcode import ProductBarcode
        primary = self.barcodes.filter(
            ProductBarcode.is_primary == True,
            ProductBarcode.is_active == True
        ).first()
        return primary.barcode if primary else None

    @property
    def all_barcodes(self):
        """获取所有活跃条码"""
        from app.models.product_barcode import ProductBarcode
        return [barcode.barcode for barcode in self.barcodes.filter(ProductBarcode.is_active == True).all()]
