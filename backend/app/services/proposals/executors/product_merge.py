"""商品合并执行器：源商品的价格/条码/别名/营养/收藏等迁移到目标商品，软删源商品。

payload: { target_product_id: int }
entity_id: source_product_id

合并只允许同一原料；数量关联需先解除。所有迁移都记录 snapshot，可完整回滚。
"""
from typing import Optional

from app.services.proposals.base import ApplyResult, ProposalExecutor
from app.services.proposals.executors._crud_base import _json_safe
from app.core.exceptions import LocalizedHTTPException


class ProductMergeExecutor(ProposalExecutor):
    entity_type = "product_merge"

    def entity_label(self, db, proposal) -> Optional[str]:
        from app.models.product_entity import Product
        eid = proposal.entity_id
        p = db.query(Product).get(eid) if eid else None
        return f"商品「{p.name}」" if p else None

    def _counts(self, db, source_id: int, target_id: int) -> dict:
        from app.models.product import ProductRecord
        from app.models.user_favorite import UserFavorite
        from app.models.product_barcode import ProductBarcode

        return {
            "records": db.query(ProductRecord).filter(
                ProductRecord.product_id == source_id,
                ProductRecord.is_active == True,  # noqa: E712
            ).count(),
            "barcodes": db.query(ProductBarcode).filter(
                ProductBarcode.product_id == source_id,
                ProductBarcode.is_active == True,  # noqa: E712
            ).count(),
            "favorites": db.query(UserFavorite).filter(
                UserFavorite.entity_type == "product",
                UserFavorite.entity_id == source_id,
            ).count(),
        }

    def build_snapshot(self, db, proposal) -> dict:
        from app.models.product_entity import Product
        eid = proposal.entity_id
        target_id = (proposal.payload or {}).get("target_product_id")
        src = db.query(Product).get(eid) if eid else None
        tgt = db.query(Product).get(target_id) if target_id else None
        counts = self._counts(db, eid, target_id) if eid else {}
        return {
            "source_name": src.name if src else "?",
            "target_name": tgt.name if tgt else "?",
            "affected_records_count": counts.get("records", 0),
            "affected_barcodes_count": counts.get("barcodes", 0),
            "affected_favorites_count": counts.get("favorites", 0),
        }

    def validate(self, db, proposal) -> None:
        from app.models.product_entity import Product
        eid = proposal.entity_id
        payload = proposal.payload or {}
        target_id = payload.get("target_product_id")
        if eid is None or target_id is None:
            raise LocalizedHTTPException(status_code=400, message='需要源商品 ID 和目标商品 ID')
        if eid == target_id:
            raise LocalizedHTTPException(status_code=400, message='不能合并到自身')

        src = db.query(Product).filter(
            Product.id == eid, Product.is_active == True  # noqa: E712
        ).first()
        if src is None:
            raise LocalizedHTTPException(status_code=404, message='源商品不存在或已删除')

        tgt = db.query(Product).filter(
            Product.id == target_id, Product.is_active == True  # noqa: E712
        ).first()
        if tgt is None:
            raise LocalizedHTTPException(status_code=404, message='目标商品不存在或已删除')

        if src.ingredient_id != tgt.ingredient_id:
            raise LocalizedHTTPException(status_code=400, message='只能合并同一原料下的商品')

        from app.services.entity_link_service import get_links_for_entity
        for product in (src, tgt):
            if get_links_for_entity(db, "product", product.id):
                raise LocalizedHTTPException(
                    status_code=400,
                    message='商品「{name}」已有关联，请先在单位与密度解除关联后再合并',
                    name=product.name,
                )

    def preview(self, db, proposal) -> dict:
        from app.models.product_entity import Product
        eid = proposal.entity_id
        target_id = (proposal.payload or {}).get("target_product_id")
        src = db.query(Product).get(eid) if eid else None
        tgt = db.query(Product).get(target_id) if target_id else None
        counts = self._counts(db, eid, target_id) if eid else {}
        return {
            "source": src.name if src else "?",
            "target": tgt.name if tgt else "?",
            "affected_price_records": counts.get("records", 0),
            "affected_barcodes": counts.get("barcodes", 0),
            "affected_favorites": counts.get("favorites", 0),
            "note": "价格/条码/收藏等将迁移到目标商品，源商品将被软删除",
        }

    @staticmethod
    def _union(existing, extra) -> list:
        out = list(existing or [])
        for item in extra or []:
            if item not in out:
                out.append(item)
        return out

    def _move_favorites(self, db, source_id: int, target_id: int) -> dict:
        from app.models.user_favorite import UserFavorite

        rows = db.query(UserFavorite).filter(
            UserFavorite.entity_type == "product",
            UserFavorite.entity_id == source_id,
        ).all()
        moved, removed = [], []
        for row in rows:
            existing = db.query(UserFavorite).filter(
                UserFavorite.user_id == row.user_id,
                UserFavorite.entity_type == "product",
                UserFavorite.entity_id == target_id,
            ).first()
            if existing is not None:
                removed.append({"user_id": row.user_id, "entity_id": source_id})
                db.delete(row)
            else:
                row.entity_id = target_id
                moved.append(row.id)
        return {"moved": moved, "removed": removed}

    def _move_weight_overrides(self, db, source_id: int, target_id: int) -> dict:
        from app.models.user_product_weight_override import UserProductWeightOverride

        rows = db.query(UserProductWeightOverride).filter(
            UserProductWeightOverride.product_id == source_id
        ).all()
        moved, removed = [], []
        for row in rows:
            existing = db.query(UserProductWeightOverride).filter(
                UserProductWeightOverride.user_id == row.user_id,
                UserProductWeightOverride.product_id == target_id,
            ).first()
            if existing is not None:
                removed.append({"user_id": row.user_id, "weight": row.weight})
                db.delete(row)
            else:
                row.product_id = target_id
                moved.append(row.id)
        return {"moved": moved, "removed": removed}

    def _move_merchant_orders(self, db, source_id: int, target_id: int) -> dict:
        from app.models.user_merchant_product_order import UserMerchantProductOrder

        rows = db.query(UserMerchantProductOrder).filter(
            UserMerchantProductOrder.product_id == source_id
        ).all()
        moved, removed = [], []
        for row in rows:
            existing = db.query(UserMerchantProductOrder).filter(
                UserMerchantProductOrder.user_id == row.user_id,
                UserMerchantProductOrder.merchant_id == row.merchant_id,
                UserMerchantProductOrder.product_id == target_id,
                UserMerchantProductOrder.session_date == row.session_date,
            ).first()
            if existing is not None:
                removed.append({
                    "user_id": row.user_id,
                    "merchant_id": row.merchant_id,
                    "session_date": _json_safe(row.session_date),
                    "sort_order": row.sort_order,
                })
                db.delete(row)
            else:
                row.product_id = target_id
                moved.append(row.id)
        return {"moved": moved, "removed": removed}

    def apply(self, db, proposal) -> ApplyResult:
        from app.models.product_entity import Product
        from app.models.product import ProductRecord
        from app.services import product_barcode_service as barcode_svc
        from app.utils.database_helpers import serialize_tags, deserialize_tags

        eid = proposal.entity_id
        target_id = (proposal.payload or {}).get("target_product_id")

        src = db.query(Product).filter(
            Product.id == eid, Product.is_active == True  # noqa: E712
        ).first()
        tgt = db.query(Product).filter(
            Product.id == target_id, Product.is_active == True  # noqa: E712
        ).first()
        if not src or not tgt:
            raise LocalizedHTTPException(status_code=404, message='源商品或目标商品不存在')

        record_ids = [
            r.id
            for r in db.query(ProductRecord)
            .filter(ProductRecord.product_id == eid, ProductRecord.is_active == True)  # noqa: E712
            .all()
        ]
        snapshot = {
            "source_id": eid,
            "source_is_active": True,
            "target_id": target_id,
            "source_name": src.name,
            "target_name": tgt.name,
            "target_aliases": _json_safe(tgt.aliases or []),
            "target_tags": _json_safe(tgt.tags),
            "target_custom_nutrition_data": _json_safe(tgt.custom_nutrition_data),
            "target_custom_nutrition_source": _json_safe(tgt.custom_nutrition_source),
            "target_spec_group_id": tgt.spec_group_id,
        }

        # 价格记录迁移（product_name 是快照列，一并改成目标商品名）
        if record_ids:
            db.query(ProductRecord).filter(
                ProductRecord.id.in_(record_ids)
            ).update(
                {ProductRecord.product_id: target_id, ProductRecord.product_name: tgt.name},
                synchronize_session=False,
            )

        # 条码迁移
        snapshot["barcodes"] = barcode_svc.move_barcodes(db, src, tgt)

        # 别名/标签并集
        tgt_aliases = list(tgt.aliases or [])
        tgt.aliases = self._union(tgt_aliases, src.aliases or [])
        tgt_tags = deserialize_tags(tgt.tags) if tgt.tags else []
        src_tags = deserialize_tags(src.tags) if src.tags else []
        tgt.tags = serialize_tags(self._union(tgt_tags, src_tags))

        # 营养/规格组：目标为空时继承源
        if not tgt.custom_nutrition_data and src.custom_nutrition_data:
            tgt.custom_nutrition_data = src.custom_nutrition_data
            tgt.custom_nutrition_source = src.custom_nutrition_source
        if tgt.spec_group_id is None and src.spec_group_id:
            tgt.spec_group_id = src.spec_group_id

        snapshot["favorites"] = self._move_favorites(db, eid, target_id)
        snapshot["weight_overrides"] = self._move_weight_overrides(db, eid, target_id)
        snapshot["merchant_orders"] = self._move_merchant_orders(db, eid, target_id)

        src.is_active = False
        db.flush()

        return ApplyResult(
            snapshot=snapshot,
            revert_payload={
                "record_ids": record_ids,
                "source_id": eid,
                "target_id": target_id,
            },
            summary=f"已合并到「{tgt.name}」（迁移 {len(record_ids)} 条价格记录、{len(snapshot['barcodes'].get('moved_ids', []))} 个条码）",
        )

    def revert(self, db, proposal) -> None:
        from app.models.product_entity import Product
        from app.models.product import ProductRecord
        from app.models.user_favorite import UserFavorite
        from app.models.user_product_weight_override import UserProductWeightOverride
        from app.models.user_merchant_product_order import UserMerchantProductOrder
        from datetime import date
        from app.services import product_barcode_service as barcode_svc
        from app.utils.database_helpers import serialize_tags

        rp = proposal.revert_payload or {}
        snap = proposal.snapshot or {}

        record_ids = rp.get("record_ids") or snap.get("record_ids") or []
        source_id = rp.get("source_id") or snap.get("source_id")
        target_id = rp.get("target_id") or snap.get("target_id")

        # 价格记录还原
        if record_ids and source_id:
            restore_values = {ProductRecord.product_id: source_id}
            if snap.get("source_name"):
                restore_values[ProductRecord.product_name] = snap["source_name"]
            db.query(ProductRecord).filter(
                ProductRecord.id.in_(record_ids)
            ).update(restore_values, synchronize_session=False)

        # 条码还原
        if snap.get("barcodes"):
            barcode_svc.revert_moved_barcodes(db, snap["barcodes"])

        # 目标别名/标签/营养/组还原
        tgt = db.query(Product).get(target_id) if target_id else None
        if tgt is not None:
            if "target_aliases" in snap:
                tgt.aliases = snap["target_aliases"]
            if "target_tags" in snap:
                tgt.tags = snap["target_tags"]
            if "target_custom_nutrition_data" in snap:
                tgt.custom_nutrition_data = snap["target_custom_nutrition_data"]
                tgt.custom_nutrition_source = snap.get("target_custom_nutrition_source")
            if "target_spec_group_id" in snap:
                tgt.spec_group_id = snap["target_spec_group_id"]

        # 收藏还原
        fav = snap.get("favorites") or {}
        if fav:
            if fav.get("moved"):
                db.query(UserFavorite).filter(
                    UserFavorite.id.in_(fav["moved"])
                ).update({"entity_id": source_id}, synchronize_session=False)
            for item in fav.get("removed") or []:
                exists = db.query(UserFavorite).filter(
                    UserFavorite.user_id == item["user_id"],
                    UserFavorite.entity_type == "product",
                    UserFavorite.entity_id == item["entity_id"],
                ).first()
                if exists is None:
                    db.add(UserFavorite(
                        user_id=item["user_id"],
                        entity_type="product",
                        entity_id=item["entity_id"],
                    ))

        # 权重覆盖还原
        weights = snap.get("weight_overrides") or {}
        if weights:
            if weights.get("moved"):
                db.query(UserProductWeightOverride).filter(
                    UserProductWeightOverride.id.in_(weights["moved"])
                ).update({"product_id": source_id}, synchronize_session=False)
            for item in weights.get("removed") or []:
                exists = db.query(UserProductWeightOverride).filter(
                    UserProductWeightOverride.user_id == item["user_id"],
                    UserProductWeightOverride.product_id == source_id,
                ).first()
                if exists is None:
                    db.add(UserProductWeightOverride(
                        user_id=item["user_id"],
                        product_id=source_id,
                        weight=item["weight"],
                    ))

        # 商家常用顺序还原
        orders = snap.get("merchant_orders") or {}
        if orders:
            if orders.get("moved"):
                db.query(UserMerchantProductOrder).filter(
                    UserMerchantProductOrder.id.in_(orders["moved"])
                ).update({"product_id": source_id}, synchronize_session=False)
            for item in orders.get("removed") or []:
                session_date = item["session_date"]
                if isinstance(session_date, str):
                    session_date = date.fromisoformat(session_date)
                exists = db.query(UserMerchantProductOrder).filter(
                    UserMerchantProductOrder.user_id == item["user_id"],
                    UserMerchantProductOrder.merchant_id == item["merchant_id"],
                    UserMerchantProductOrder.product_id == source_id,
                    UserMerchantProductOrder.session_date == session_date,
                ).first()
                if exists is None:
                    db.add(UserMerchantProductOrder(
                        user_id=item["user_id"],
                        merchant_id=item["merchant_id"],
                        product_id=source_id,
                        session_date=session_date,
                        sort_order=item["sort_order"],
                    ))

        # 复活源商品
        if source_id:
            src = db.query(Product).get(source_id)
            if src is not None:
                src.is_active = snap.get("source_is_active", True)
        db.flush()
