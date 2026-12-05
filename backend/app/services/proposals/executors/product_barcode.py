"""商品条码执行器：更新/删除条码走审核（新增条码由端点直接生效）。

entity_id = ProductBarcode.id。
payload（update）：barcode / barcode_type / is_primary / is_active / updated_by。
删除为软删，revert 可复活并恢复主条码。
"""
from typing import Optional

from app.models.product_barcode import ProductBarcode
from app.services.proposals.base import ApplyResult, ProposalExecutor
from app.services.proposals.executors._crud_base import _json_safe
from app.services import product_barcode_service as barcode_svc
from app.core.exceptions import LocalizedHTTPException


class ProductBarcodeExecutor(ProposalExecutor):
    entity_type = "product_barcode"

    def _row(self, db, proposal):
        eid = proposal.entity_id
        return db.query(ProductBarcode).get(eid) if eid else None

    def validate(self, db, proposal) -> None:
        if proposal.action not in ("update", "delete"):
            raise LocalizedHTTPException(status_code=400, message="条码仅支持 update/delete 提议")
        row = self._row(db, proposal)
        if row is None or not row.is_active:
            raise LocalizedHTTPException(status_code=404, message="条码不存在或已删除")
        payload = proposal.payload or {}
        new_code = (payload.get("barcode") or "").strip()
        if proposal.action == "update" and new_code and new_code != row.barcode:
            dup = (
                db.query(ProductBarcode)
                .filter(
                    ProductBarcode.barcode == new_code,
                    ProductBarcode.is_active == True,  # noqa: E712
                    ProductBarcode.id != row.id,
                )
                .first()
            )
            if dup is not None:
                raise LocalizedHTTPException(status_code=400, message="条码已存在")

    def build_snapshot(self, db, proposal) -> dict:
        row = self._row(db, proposal)
        if row is None:
            return {}
        snap = {c.name: _json_safe(getattr(row, c.name)) for c in row.__table__.columns}
        snap["sibling_primary_ids"] = [
            r.id
            for r in barcode_svc.list_active(db, row.product_id)
            if r.is_primary and r.id != row.id
        ]
        return snap

    def preview(self, db, proposal) -> dict:
        row = self._row(db, proposal)
        return {
            "barcode_id": proposal.entity_id,
            "product_id": row.product_id if row else None,
            "barcode": row.barcode if row else None,
            "action": proposal.action,
        }

    def apply(self, db, proposal) -> ApplyResult:
        row = self._row(db, proposal)
        if row is None:
            raise LocalizedHTTPException(status_code=404, message="条码不存在")
        old = {c.name: _json_safe(getattr(row, c.name)) for c in row.__table__.columns}
        sibling_ids = [
            r.id
            for r in barcode_svc.list_active(db, row.product_id)
            if r.is_primary and r.id != row.id
        ]

        if proposal.action == "delete":
            barcode_svc.soft_delete_barcode(db, row, (proposal.payload or {}).get("updated_by"))
            return ApplyResult(
                snapshot={**old, "sibling_primary_ids": sibling_ids},
                revert_payload={"restore_active": True, "sibling_primary_ids": sibling_ids},
                summary=f"已软删条码 {old.get('barcode')}",
            )

        payload = proposal.payload or {}
        product = row.product
        # 修改条码值
        new_code = (payload.get("barcode") or "").strip()
        if new_code and new_code != row.barcode:
            row.barcode = new_code
        if payload.get("barcode_type") is not None:
            row.barcode_type = payload["barcode_type"]
        if payload.get("updated_by") is not None:
            row.updated_by = payload["updated_by"]

        if payload.get("is_primary") is True:
            barcode_svc.set_primary(db, product, row.barcode, row.updated_by)
        elif payload.get("is_primary") is False:
            row.is_primary = False
        if payload.get("is_active") is False:
            barcode_svc.soft_delete_barcode(db, row, row.updated_by)
            return ApplyResult(
                snapshot={**old, "sibling_primary_ids": sibling_ids},
                revert_payload={"restore_active": True, "sibling_primary_ids": sibling_ids},
                summary=f"已停用条码 {old.get('barcode')}",
            )

        barcode_svc.ensure_primary(db, product, row.updated_by)
        db.flush()
        return ApplyResult(
            snapshot={**old, "sibling_primary_ids": sibling_ids},
            revert_payload={"restore": old, "sibling_primary_ids": sibling_ids},
            summary=f"已更新条码 {row.barcode}",
        )

    def revert(self, db, proposal) -> None:
        rp = proposal.revert_payload or {}
        snap = proposal.snapshot or {}
        row = self._row(db, proposal)
        if row is None:
            return
        # 恢复行字段（update 用 restore；delete 用 snapshot 全列）
        restore = rp.get("restore") or snap
        for key in ("product_id", "barcode", "barcode_type", "is_primary", "is_active"):
            if key in restore and restore[key] is not None:
                setattr(row, key, restore[key])
        row.is_active = True if rp.get("restore_active") else restore.get("is_active", True)
        db.flush()
        # 恢复其他主条码标记
        sibling_ids = set(rp.get("sibling_primary_ids") or [])
        for other in barcode_svc.list_active(db, row.product_id):
            if other.id == row.id:
                continue
            other.is_primary = other.id in sibling_ids
        product = row.product
        if product is not None:
            barcode_svc.ensure_primary(db, product)
        db.flush()

    def entity_label(self, db, proposal) -> Optional[str]:
        row = self._row(db, proposal)
        if row is None:
            return None
        name = row.product.name if row.product else "?"
        return f"商品「{name}」条码 {row.barcode}"
