"""商品规格组：同一商品的不同规格共享营养成分表。

价格记录、条码、包装单位仍按单个 Product 独立；组只承载共享营养。
"""
from sqlalchemy import Column, Integer, String, ForeignKey, JSON
from sqlalchemy.orm import relationship

from app.core.base_model import AuditMixin
from app.core.database import Base


class ProductSpecGroup(Base, AuditMixin):
    __tablename__ = "product_spec_groups"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(200), nullable=False, index=True)
    ingredient_id = Column(Integer, ForeignKey("ingredients.id"), nullable=False, index=True)
    custom_nutrition_data = Column(JSON, nullable=True)
    custom_nutrition_source = Column(String(50), default="custom")

    products = relationship("Product", back_populates="spec_group")

    def __repr__(self):
        return f"<ProductSpecGroup(id={self.id}, name={self.name}, ingredient_id={self.ingredient_id})>"
