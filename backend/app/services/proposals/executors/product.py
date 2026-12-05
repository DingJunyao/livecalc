"""商品执行器：CRUD + 软删（delete 级联 ProductRecord，revert 反级联复活）。

继承 CrudExecutorBase：update 吃基类 setattr；delete 覆写——
唯一商品检查（原料的唯一活跃商品拒删）+ 软删 Product + 级联软删其 ProductRecord +
snapshot；revert 按 snapshot 反级联复活 Product + ProductRecord。

payload 期望（update）：商品基本信息字段（name/brand/barcode/ingredient_id/tags/aliases/updated_by）。
entity_id：Product.id。
"""
from fastapi import HTTPException
from sqlalchemy.orm import Session

from app.services.proposals.base import ApplyResult
from app.services.proposals.executors._crud_base import CrudExecutorBase, _json_safe
from app.models.product_entity import Product
from app.models.product import ProductRecord
from app.models.product_barcode import ProductBarcode
from app.services import product_barcode_service as barcode_svc
from app.services import product_spec_group_service as group_svc
from app.core.exceptions import LocalizedHTTPException


class ProductExecutor(CrudExecutorBase):
    entity_type = "product"
    model_class = Product

    def validate(self, db: Session, proposal) -> None:
        action = proposal.action
        if action == "create":
            return  # 商品 create 不在本次范围
        eid = proposal.entity_id
        if eid is None:
            raise LocalizedHTTPException(status_code=400, message='update/delete 需 entity_id')
        obj = (
            db.query(Product)
            .filter(Product.id == eid, Product.is_active.is_(True))
            .first()
        )
        if obj is None:
            raise LocalizedHTTPException(status_code=404, message='商品 {eid} 不存在或已删除', eid=eid)
        # update 中的 barcode 走条码表，执行期再查一次唯一性
        if action == "update":
            payload = proposal.payload or {}
            if payload.get("spec_group_id") is not None:
                group_svc.validate_group_for_product(db, obj, payload["spec_group_id"])
            code = (payload.get("barcode") or "").strip()
            if code:
                dup = (
                    db.query(ProductBarcode)
                    .filter(
                        ProductBarcode.barcode == code,
                        ProductBarcode.is_active == True,  # noqa: E712
                        ProductBarcode.product_id != eid,
                    )
                    .first()
                )
                if dup is not None:
                    raise LocalizedHTTPException(status_code=400, message='条码已存在')
                legacy = (
                    db.query(Product)
                    .filter(Product.barcode == code, Product.id != eid)
                    .first()
                )
                if legacy is not None:
                    raise LocalizedHTTPException(status_code=400, message='条码已存在')

    def build_snapshot(self, db: Session, proposal) -> dict:
        """覆写：delete 动作额外附带级联价格记录数量（供审核台展示影响范围）。"""
        snap = super().build_snapshot(db, proposal)
        if proposal.action == "delete":
            eid = proposal.entity_id
            if eid is not None:
                record_count = (
                    db.query(ProductRecord)
                    .filter(ProductRecord.product_id == eid)
                    .count()
                )
                snap["cascade_record_count"] = record_count
        return snap

    def apply(self, db: Session, proposal) -> ApplyResult:
        if proposal.action == "delete":
            return self._apply_delete(db, proposal)
        if proposal.action == "update" and (
            "barcode" in (proposal.payload or {}) or "spec_group_id" in (proposal.payload or {})
        ):
            return self._apply_update_with_barcode(db, proposal)
        result = super().apply(db, proposal)
        if proposal.action == "update":
            self._sync_record_names(db, proposal, result)
        return result

    def _apply_update_with_barcode(self, db: Session, proposal) -> ApplyResult:
        """update 同时改主条码/规格组：其余字段照常 setattr。"""
        eid = proposal.entity_id
        obj = db.query(Product).get(eid)
        if obj is None:
            raise LocalizedHTTPException(status_code=404, message='商品 {eid} 不存在', eid=eid)
        payload = dict(proposal.payload or {})
        has_barcode = "barcode" in payload
        has_group = "spec_group_id" in payload
        new_code = payload.pop("barcode", None) if has_barcode else None
        group_id = payload.pop("spec_group_id", None) if has_group else None
        snapshot = {k: _json_safe(getattr(obj, k)) for k in payload if hasattr(obj, k)}
        for key, value in payload.items():
            if hasattr(obj, key):
                setattr(obj, key, value)
        old_code = barcode_svc.primary_barcode_string(db, obj) if has_barcode else None
        group_restore = None
        if has_barcode:
            barcode_svc.set_primary(db, obj, new_code or None, payload.get("updated_by"))
        if has_group:
            group_restore = group_svc.attach_product(
                db, obj, group_id, payload.get("updated_by")
            )
        db.flush()
        result = ApplyResult(
            snapshot={
                **snapshot,
                "_old_primary_barcode": old_code if has_barcode else None,
                "_has_barcode": has_barcode,
                "_group_restore": group_restore,
            },
            revert_payload={
                "restore": snapshot,
                "_old_primary_barcode": old_code if has_barcode else None,
                "_has_barcode": has_barcode,
                "_group_restore": group_restore,
            },
            summary=f"已更新商品 {eid}",
        )
        self._sync_record_names(db, proposal, result)
        return result

    def _sync_record_names(self, db: Session, proposal, result: ApplyResult) -> None:
        """商品改名时同步其价格记录的 product_name 快照列。

        product_records.product_name 是写入时快照（NOT NULL），价格列表/详情/历史/
        商家价格都直接读它；不同步的话改名后价格信息里仍是旧名。
        只记录"改名前后确实不同"的行，供 revert 逐行还原（通常为空或很小）。
        """
        new_name = (proposal.payload or {}).get("name")
        eid = proposal.entity_id
        if not new_name or eid is None:
            return
        rows = (
            db.query(ProductRecord.id, ProductRecord.product_name)
            .filter(ProductRecord.product_id == eid)
            .all()
        )
        restore = {
            str(row.id): row.product_name
            for row in rows
            if row.product_name != new_name
        }
        if not restore:
            return
        db.query(ProductRecord).filter(
            ProductRecord.id.in_([int(i) for i in restore])
        ).update({ProductRecord.product_name: new_name}, synchronize_session=False)
        result.revert_payload["record_name_restore"] = restore

    def _apply_delete(self, db: Session, proposal) -> ApplyResult:
        eid = proposal.entity_id
        obj = (
            db.query(Product)
            .filter(Product.id == eid, Product.is_active.is_(True))
            .first()
        )
        if obj is None:
            raise LocalizedHTTPException(status_code=404, message='商品 {eid} 不存在或已删除', eid=eid)

        # 唯一商品检查：原料的唯一活跃商品不能删（双层检查之执行器侧）
        sibling_count = (
            db.query(Product)
            .filter(
                Product.ingredient_id == obj.ingredient_id,
                Product.is_active.is_(True),
                Product.id != eid,
            )
            .count()
        )
        if sibling_count == 0:
            raise LocalizedHTTPException(status_code=400, message='「{name}」是其所属原料的唯一商品，无法删除。请先为该原料添加其他商品后再删除。', name=obj.name)

        # snapshot 级联 ProductRecord id（供 revert 复活）
        record_ids = [
            r.id
            for r in db.query(ProductRecord)
            .filter(ProductRecord.product_id == eid)
            .all()
        ]

        # 主记录全列快照（**必须在置 is_active=False 之前**，对齐基类 _crud_base.py:81 顺序）
        snapshot = {c.name: _json_safe(getattr(obj, c.name)) for c in obj.__table__.columns}
        snapshot["_cascade_record_ids"] = record_ids
        snapshot["cascade_record_count"] = len(record_ids)

        # 软删 Product + 级联软删 ProductRecord
        obj.is_active = False
        if record_ids:
            db.query(ProductRecord).filter(
                ProductRecord.product_id == eid
            ).update({"is_active": False}, synchronize_session=False)

        return ApplyResult(
            snapshot=snapshot,
            revert_payload={"restore_active": True, "cascade_record_ids": record_ids},
            summary=f"已软删商品 {eid}（级联 {len(record_ids)} 条价格记录）",
        )

    def revert(self, db: Session, proposal) -> None:
        if proposal.action != "delete":
            super().revert(db, proposal)
            rp = proposal.revert_payload or {}
            obj = db.query(Product).get(eid) if (eid := proposal.entity_id) else None
            if obj is not None and rp.get("_has_barcode"):
                barcode_svc.set_primary(db, obj, rp.get("_old_primary_barcode"))
            if obj is not None and rp.get("_group_restore"):
                group_svc.revert_attach(db, obj, rp["_group_restore"])
            # 还原改名同步过的价格记录名（逐行旧值）
            restore = (proposal.revert_payload or {}).get("record_name_restore") or {}
            for record_id, old_name in restore.items():
                db.query(ProductRecord).filter(
                    ProductRecord.id == int(record_id)
                ).update(
                    {ProductRecord.product_name: old_name},
                    synchronize_session=False,
                )
            return
        rp = proposal.revert_payload or {}
        eid = proposal.entity_id
        obj = db.query(Product).get(eid) if eid else None
        if obj is not None:
            obj.is_active = True
        # 反级联：复活 ProductRecord
        cascade_ids = rp.get("cascade_record_ids") or []
        if cascade_ids:
            db.query(ProductRecord).filter(
                ProductRecord.id.in_(cascade_ids)
            ).update({"is_active": True}, synchronize_session=False)
