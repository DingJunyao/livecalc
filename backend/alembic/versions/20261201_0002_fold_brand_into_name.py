"""把未出现在名称中的品牌折叠进商品名称（品牌字段逻辑删除前的数据保全）

Revision ID: 20261201_0002
Revises: 20261201_0001
Create Date: 2026-12-01
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "20261201_0002"
down_revision: Union[str, None] = "20261201_0001"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if "products" not in inspector.get_table_names():
        return
    cols = {c["name"] for c in inspector.get_columns("products")}
    if "brand" not in cols or "name" not in cols:
        return

    rows = bind.execute(sa.text(
        "SELECT id, name, brand FROM products WHERE brand IS NOT NULL AND TRIM(brand) <> ''"
    )).fetchall()
    changed = []
    for pid, name, brand in rows:
        brand = (brand or "").strip()
        name = name or ""
        if not brand or brand in name:
            continue
        # 品牌可能写成「好侍 百梦多」「金沙河*冀南香」：只补名称里缺的片段
        import re as _re
        tokens = [t for t in _re.split(r"[\s*]+", brand) if t]
        missing = [t for t in tokens if t not in name]
        if not missing:
            continue
        new_name = f"{' '.join(missing)} {name}"[:200]
        bind.execute(sa.text("UPDATE products SET name = :name WHERE id = :id"), {"name": new_name, "id": pid})
        bind.execute(
            sa.text("UPDATE product_records SET product_name = :name WHERE product_id = :id"),
            {"name": new_name, "id": pid},
        )
        changed.append((pid, name, new_name))
    if changed:
        print(f"[brand fold] 已更新 {len(changed)} 个商品名称：")
        for pid, old, new in changed:
            print(f"  #{pid}: {old} -> {new}")


def downgrade() -> None:
    # 品牌折叠不可逆（原名未持久化）；保留品牌列即可，无需回滚数据
    pass
