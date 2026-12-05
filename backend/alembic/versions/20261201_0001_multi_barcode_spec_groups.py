"""多条码收口 + 商品规格组

Revision ID: 20261201_0001
Revises: 20261112_0001
Create Date: 2026-12-01

幂等迁移：不假设 20260314_0001 是否真正执行过（线上库可能仍保留 products.barcode）。
- 建 product_spec_groups
- products 加 spec_group_id
- products.barcode 回填 product_barcodes
- product_barcodes 去重并建唯一索引
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "20261201_0001"
down_revision: Union[str, None] = "20261112_0001"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def _table_names(bind) -> set:
    return set(sa.inspect(bind).get_table_names())


def _column_names(bind, table: str) -> set:
    try:
        return {c["name"] for c in sa.inspect(bind).get_columns(table)}
    except Exception:
        return set()


def _index_names(bind, table: str) -> set:
    try:
        return {i["name"] for i in sa.inspect(bind).get_indexes(table)}
    except Exception:
        return set()


def upgrade() -> None:
    bind = op.get_bind()
    tables = _table_names(bind)

    if "product_spec_groups" not in tables:
        op.create_table(
            "product_spec_groups",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("name", sa.String(length=200), nullable=False),
            sa.Column("ingredient_id", sa.Integer(), nullable=False),
            sa.Column("custom_nutrition_data", sa.JSON(), nullable=True),
            sa.Column("custom_nutrition_source", sa.String(length=50), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("CURRENT_TIMESTAMP")),
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("CURRENT_TIMESTAMP")),
            sa.Column("created_by", sa.Integer(), nullable=True),
            sa.Column("updated_by", sa.Integer(), nullable=True),
            sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.text("1")),
            sa.ForeignKeyConstraint(["ingredient_id"], ["ingredients.id"]),
            sa.ForeignKeyConstraint(["created_by"], ["users.id"]),
            sa.ForeignKeyConstraint(["updated_by"], ["users.id"]),
        )
        op.create_index("ix_product_spec_groups_id", "product_spec_groups", ["id"])
        op.create_index("ix_product_spec_groups_name", "product_spec_groups", ["name"])
        op.create_index("ix_product_spec_groups_ingredient_id", "product_spec_groups", ["ingredient_id"])

    if "products" in tables and "spec_group_id" not in _column_names(bind, "products"):
        op.add_column("products", sa.Column("spec_group_id", sa.Integer(), nullable=True))
        op.create_index("ix_products_spec_group_id", "products", ["spec_group_id"])

    if "product_barcodes" not in tables or "products" not in tables:
        return

    conn = bind
    # 1) 清理重复码：同码只保留 id 最小的活跃行
    rows = conn.execute(sa.text(
        "SELECT id, barcode, is_active, is_primary FROM product_barcodes ORDER BY id"
    )).fetchall()
    seen = set()
    for row in rows:
        barcode = (row[1] or "").strip()
        if not barcode:
            conn.execute(sa.text("UPDATE product_barcodes SET is_active = 0, is_primary = 0 WHERE id = :id"), {"id": row[0]})
            continue
        if barcode in seen:
            conn.execute(sa.text("UPDATE product_barcodes SET is_active = 0, is_primary = 0 WHERE id = :id"), {"id": row[0]})
            continue
        seen.add(barcode)

    # 2) products.barcode 回填
    product_cols = _column_names(bind, "products")
    if "barcode" in product_cols:
        product_rows = conn.execute(sa.text(
            "SELECT id, barcode, created_at, updated_at FROM products "
            "WHERE barcode IS NOT NULL AND TRIM(barcode) <> ''"
        )).fetchall()
        for pid, barcode, created_at, updated_at in product_rows:
            code = (barcode or "").strip()
            if not code or code in seen:
                continue
            has_primary = conn.execute(sa.text(
                "SELECT COUNT(*) FROM product_barcodes WHERE product_id = :pid AND is_primary = 1 AND is_active = 1"
            ), {"pid": pid}).scalar()
            conn.execute(sa.text(
                "INSERT INTO product_barcodes "
                "(product_id, barcode, barcode_type, is_primary, is_active, created_at, updated_at) "
                "VALUES (:pid, :barcode, 'gtin', :primary, 1, :created_at, :updated_at)"
            ), {
                "pid": pid,
                "barcode": code,
                "primary": 0 if has_primary else 1,
                "created_at": created_at,
                "updated_at": updated_at,
            })
            seen.add(code)

    # 3) 唯一索引（各引擎分别处理）
    dialect = bind.dialect.name
    if "uq_product_barcodes_barcode" not in _index_names(bind, "product_barcodes"):
        if dialect == "mysql":
            conn.execute(sa.text(
                "CREATE UNIQUE INDEX uq_product_barcodes_barcode ON product_barcodes (barcode)"
            ))
        else:
            conn.execute(sa.text(
                "CREATE UNIQUE INDEX IF NOT EXISTS uq_product_barcodes_barcode ON product_barcodes (barcode)"
            ))


def downgrade() -> None:
    bind = op.get_bind()
    tables = _table_names(bind)
    if "product_barcodes" in tables and "uq_product_barcodes_barcode" in _index_names(bind, "product_barcodes"):
        op.drop_index("uq_product_barcodes_barcode", table_name="product_barcodes")
    if "products" in tables and "spec_group_id" in _column_names(bind, "products"):
        try:
            op.drop_index("ix_products_spec_group_id", table_name="products")
        except Exception:
            pass
        op.drop_column("products", "spec_group_id")
    if "product_spec_groups" in tables:
        op.drop_table("product_spec_groups")
