"""商品入组前营养快照（解散规格组时恢复/派发用）

Revision ID: 20261201_0003
Revises: 20261201_0002
Create Date: 2026-12-01
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "20261201_0003"
down_revision: Union[str, None] = "20261201_0002"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if "products" not in inspector.get_table_names():
        return
    cols = {c["name"] for c in inspector.get_columns("products")}
    if "pre_group_custom_nutrition_data" not in cols:
        op.add_column("products", sa.Column("pre_group_custom_nutrition_data", sa.JSON(), nullable=True))
    if "pre_group_custom_nutrition_source" not in cols:
        op.add_column("products", sa.Column("pre_group_custom_nutrition_source", sa.String(length=50), nullable=True))


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if "products" not in inspector.get_table_names():
        return
    cols = {c["name"] for c in inspector.get_columns("products")}
    if "pre_group_custom_nutrition_source" in cols:
        op.drop_column("products", "pre_group_custom_nutrition_source")
    if "pre_group_custom_nutrition_data" in cols:
        op.drop_column("products", "pre_group_custom_nutrition_data")
