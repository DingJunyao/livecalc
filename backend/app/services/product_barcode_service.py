"""商品条码服务：product_barcodes 是条码的唯一事实来源。

所有条码写操作（商品创建/编辑、条码子资源、合并）都应走这里，避免再次出现
「products.barcode 与 product_barcodes 两套事实」。

兼容说明：旧库可能尚未执行条码回填迁移，读取侧在 product_barcodes 为空时
会回退到遗留列 products.barcode（仅读，不再写）。旧列在后续版本清理。
"""
from typing import Dict, Iterable, List, Optional

from sqlalchemy.orm import Session

from app.core.exceptions import LocalizedHTTPException
from app.models.product_barcode import ProductBarcode


def _has_legacy_column(product) -> bool:
    return hasattr(product, "__table__") and "barcode" in product.__table__.columns


def list_active(db: Session, product_id: int) -> List[ProductBarcode]:
    return (
        db.query(ProductBarcode)
        .filter(
            ProductBarcode.product_id == product_id,
            ProductBarcode.is_active == True,  # noqa: E712
        )
        .order_by(
            ProductBarcode.is_primary.desc(),
            ProductBarcode.created_at.asc(),
            ProductBarcode.id.asc(),
        )
        .all()
    )


def get_primary(db: Session, product_id: int) -> Optional[ProductBarcode]:
    rows = list_active(db, product_id)
    for row in rows:
        if row.is_primary:
            return row
    return rows[0] if rows else None


def barcodes_for_product(db: Session, product) -> List[ProductBarcode]:
    rows = list_active(db, product.id)
    if rows:
        return rows
    legacy = getattr(product, "barcode", None) if _has_legacy_column(product) else None
    if legacy:
        # 只读兼容：返回一个未持久化的临时对象供序列化/展示
        return [
            ProductBarcode(
                id=0,
                product_id=product.id,
                barcode=legacy,
                barcode_type="internal",
                is_primary=True,
                is_active=True,
            )
        ]
    return []


def barcode_strings_for_product(db: Session, product) -> List[str]:
    return [row.barcode for row in barcodes_for_product(db, product)]


def primary_barcode_string(db: Session, product) -> Optional[str]:
    rows = barcodes_for_product(db, product)
    for row in rows:
        if row.is_primary:
            return row.barcode
    return rows[0].barcode if rows else None


def barcode_map_for_products(db: Session, products: Iterable) -> Dict[int, List[str]]:
    """批量取条码，避免列表页 N+1。无条码时回退遗留列。"""
    products = list(products)
    if not products:
        return {}
    ids = [p.id for p in products]
    rows = (
        db.query(ProductBarcode)
        .filter(
            ProductBarcode.product_id.in_(ids),
            ProductBarcode.is_active == True,  # noqa: E712
        )
        .order_by(
            ProductBarcode.is_primary.desc(),
            ProductBarcode.created_at.asc(),
            ProductBarcode.id.asc(),
        )
        .all()
    )
    grouped: Dict[int, List[str]] = {}
    for row in rows:
        grouped.setdefault(row.product_id, []).append(row.barcode)
    for product in products:
        if product.id not in grouped:
            legacy = getattr(product, "barcode", None) if _has_legacy_column(product) else None
            if legacy:
                grouped[product.id] = [legacy]
    return grouped


def _sync_legacy_primary(db: Session, product) -> None:
    """维护遗留列 products.barcode（只读兼容用），模型删列后自动失效。"""
    if not _has_legacy_column(product):
        return
    primary = get_primary(db, product.id)
    product.barcode = primary.barcode if primary else None


def _demote_others(db: Session, product_id: int, keep_id: Optional[int]) -> None:
    query = db.query(ProductBarcode).filter(
        ProductBarcode.product_id == product_id,
        ProductBarcode.is_primary == True,  # noqa: E712
    )
    if keep_id is not None:
        query = query.filter(ProductBarcode.id != keep_id)
    query.update({"is_primary": False}, synchronize_session=False)


def add_barcode(
    db: Session,
    product,
    code: str,
    barcode_type: Optional[str] = None,
    is_primary: bool = False,
    user_id: Optional[int] = None,
) -> ProductBarcode:
    """新增条码。若命中软删除的旧行则改绑并复活，避免唯一约束导致条码不可复用。"""
    code = (code or "").strip()
    if not code:
        raise LocalizedHTTPException(status_code=400, message="条码不能为空")
    if len(code) > 50:
        raise LocalizedHTTPException(status_code=400, message="条码长度不能超过 50 个字符")

    existing = (
        db.query(ProductBarcode)
        .filter(ProductBarcode.barcode == code)
        .first()
    )
    has_active = bool(list_active(db, product.id))
    if existing is not None:
        if existing.is_active:
            raise LocalizedHTTPException(status_code=400, message="条码已存在")
        # 复活并改绑
        existing.product_id = product.id
        existing.barcode_type = barcode_type or existing.barcode_type or "internal"
        existing.is_active = True
        existing.updated_by = user_id
        row = existing
    else:
        row = ProductBarcode(
            product_id=product.id,
            barcode=code,
            barcode_type=barcode_type or "internal",
            is_primary=False,
            is_active=True,
            created_by=user_id,
            updated_by=user_id,
        )
        db.add(row)

    should_primary = is_primary or not has_active
    if should_primary:
        db.flush()
        _demote_others(db, product.id, keep_id=row.id)
        row.is_primary = True
    db.flush()
    _sync_legacy_primary(db, product)
    return row


def set_primary(
    db: Session,
    product,
    code: Optional[str],
    user_id: Optional[int] = None,
) -> Optional[ProductBarcode]:
    """把指定条码设为主条码；code 为空表示取消主条码（不删除条码行）。"""
    if not code:
        _demote_others(db, product.id, keep_id=None)
        db.flush()
        _sync_legacy_primary(db, product)
        return None
    code = code.strip()
    row = (
        db.query(ProductBarcode)
        .filter(
            ProductBarcode.product_id == product.id,
            ProductBarcode.barcode == code,
            ProductBarcode.is_active == True,  # noqa: E712
        )
        .first()
    )
    if row is None:
        return add_barcode(db, product, code, is_primary=True, user_id=user_id)
    _demote_others(db, product.id, keep_id=row.id)
    row.is_primary = True
    row.updated_by = user_id
    db.flush()
    _sync_legacy_primary(db, product)
    return row


def ensure_primary(db: Session, product, user_id: Optional[int] = None) -> None:
    rows = list_active(db, product.id)
    if not rows:
        _sync_legacy_primary(db, product)
        return
    if any(row.is_primary for row in rows):
        _sync_legacy_primary(db, product)
        return
    rows[0].is_primary = True
    rows[0].updated_by = user_id
    db.flush()
    _sync_legacy_primary(db, product)


def soft_delete_barcode(db: Session, row: ProductBarcode, user_id: Optional[int] = None) -> bool:
    """软删除条码；若删的是主条码则提升同商品的下一个条码。返回是否为原主条码。"""
    was_primary = bool(row.is_primary)
    row.is_active = False
    row.is_primary = False
    row.updated_by = user_id
    db.flush()
    product = row.product
    if product is not None:
        if was_primary:
            ensure_primary(db, product, user_id)
        else:
            _sync_legacy_primary(db, product)
    return was_primary


def move_barcodes(db: Session, source, target) -> dict:
    """合并商品时迁移条码。目标已有同码则停用源行。

    返回可供 revert 的快照：moved_ids / deactivated_ids / target_old_primary_id。
    """
    target_codes = {row.barcode for row in list_active(db, target.id)}
    target_primary = get_primary(db, target.id)
    moved_ids: List[int] = []
    deactivated_ids: List[int] = []
    for row in list_active(db, source.id):
        if row.barcode in target_codes:
            row.is_active = False
            row.is_primary = False
            deactivated_ids.append(row.id)
            continue
        row.product_id = target.id
        row.is_primary = False
        moved_ids.append(row.id)
        target_codes.add(row.barcode)
    db.flush()
    if moved_ids and target_primary is None:
        first = db.query(ProductBarcode).get(moved_ids[0])
        if first is not None:
            first.is_primary = True
    db.flush()
    _sync_legacy_primary(db, source)
    _sync_legacy_primary(db, target)
    return {
        "moved_ids": moved_ids,
        "deactivated_ids": deactivated_ids,
        "target_old_primary_id": target_primary.id if target_primary else None,
        "source_id": source.id,
        "target_id": target.id,
    }


def revert_moved_barcodes(db: Session, snapshot: dict) -> None:
    """合并回滚：把迁移过的条码挪回源商品，恢复被停用的行。"""
    moved_ids = snapshot.get("moved_ids") or []
    deactivated_ids = snapshot.get("deactivated_ids") or []
    source_id = snapshot.get("source_id")
    target_old_primary_id = snapshot.get("target_old_primary_id")

    if moved_ids and source_id:
        db.query(ProductBarcode).filter(
            ProductBarcode.id.in_(moved_ids)
        ).update(
            {"product_id": source_id, "is_primary": False},
            synchronize_session=False,
        )
    if deactivated_ids:
        db.query(ProductBarcode).filter(
            ProductBarcode.id.in_(deactivated_ids)
        ).update(
            {"is_active": True, "is_primary": False},
            synchronize_session=False,
        )
    db.flush()
    # 恢复目标主条码（若合并前有）
    target_id = snapshot.get("target_id")
    if target_id:
        _demote_others(db, target_id, keep_id=target_old_primary_id)
        if target_old_primary_id:
            old = db.query(ProductBarcode).get(target_old_primary_id)
            if old is not None:
                old.is_primary = True
        from app.models.product_entity import Product

        target = db.query(Product).get(target_id)
        if target is not None:
            ensure_primary(db, target)
    from app.models.product_entity import Product

    source = db.query(Product).get(source_id) if source_id else None
    if source is not None:
        ensure_primary(db, source)
