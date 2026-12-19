"""商品规格字段 + 用户质量数量附注斤偏好

products.spec_amount / products.spec_unit_id：净含量/包装量（如 300g、500mL、3袋），
新建商品时从名称解析预填，记价表单默认数量优先取它。
users.mass_jin_annotation：质量类数量按斤附注显示（「500g（= 1 斤）」），纯展示层。

Revision ID: 20261214_0001
Revises: 20261201_0003
Create Date: 2026-12-14
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "20261214_0001"
down_revision: Union[str, None] = "20261201_0003"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    table_names = inspector.get_table_names()
    if "products" in table_names:
        cols = {c["name"] for c in inspector.get_columns("products")}
        if "spec_amount" not in cols:
            op.add_column("products", sa.Column("spec_amount", sa.Numeric(10, 3), nullable=True))
        if "spec_unit_id" not in cols:
            op.add_column(
                "products",
                sa.Column(
                    "spec_unit_id",
                    sa.Integer(),
                    sa.ForeignKey("units.id", ondelete="SET NULL"),
                    nullable=True,
                ),
            )
    if "users" in table_names:
        cols = {c["name"] for c in inspector.get_columns("users")}
        if "mass_jin_annotation" not in cols:
            op.add_column(
                "users",
                sa.Column("mass_jin_annotation", sa.Boolean(), nullable=False, server_default=sa.false()),
            )


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    table_names = inspector.get_table_names()
    if "users" in table_names:
        cols = {c["name"] for c in inspector.get_columns("users")}
        if "mass_jin_annotation" in cols:
            op.drop_column("users", "mass_jin_annotation")
    if "products" in table_names:
        cols = {c["name"] for c in inspector.get_columns("products")}
        if "spec_unit_id" in cols:
            op.drop_column("products", "spec_unit_id")
        if "spec_amount" in cols:
            op.drop_column("products", "spec_amount")
