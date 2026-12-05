"""规格组共享营养执行器：覆盖 ProductSpecGroup.custom_nutrition_data + source。"""
from typing import Optional

from app.models.product_spec_group import ProductSpecGroup
from app.services.proposals.base import ApplyResult, ProposalExecutor
from app.services.proposals.executors._crud_base import _json_safe
from app.core.exceptions import LocalizedHTTPException


class ProductSpecGroupNutritionExecutor(ProposalExecutor):
    entity_type = "product_spec_group_nutrition"

    def _group(self, db, proposal):
        eid = proposal.entity_id
        return db.query(ProductSpecGroup).get(eid) if eid else None

    def validate(self, db, proposal) -> None:
        group = self._group(db, proposal)
        if group is None or not group.is_active:
            raise LocalizedHTTPException(status_code=404, message="规格组不存在或已删除")

    def build_snapshot(self, db, proposal) -> dict:
        group = self._group(db, proposal)
        if group is None:
            return {}
        return {
            "old_custom_nutrition_data": _json_safe(group.custom_nutrition_data),
            "old_custom_nutrition_source": _json_safe(group.custom_nutrition_source),
        }

    def preview(self, db, proposal) -> dict:
        group = self._group(db, proposal)
        return {
            "spec_group_id": proposal.entity_id,
            "has_custom_nutrition": bool(group and group.custom_nutrition_data),
        }

    def apply(self, db, proposal) -> ApplyResult:
        group = self._group(db, proposal)
        if group is None:
            raise LocalizedHTTPException(status_code=404, message="规格组不存在")
        snapshot = {
            "old_custom_nutrition_data": _json_safe(group.custom_nutrition_data),
            "old_custom_nutrition_source": _json_safe(group.custom_nutrition_source),
        }
        payload = proposal.payload or {}
        group.custom_nutrition_data = payload.get("custom_nutrition_data")
        group.custom_nutrition_source = payload.get("custom_nutrition_source")
        if payload.get("updated_by") is not None:
            group.updated_by = payload["updated_by"]
        db.flush()
        return ApplyResult(
            snapshot=snapshot,
            revert_payload={"spec_group_id": group.id},
            summary=f"规格组 {group.id} 共享营养已更新",
        )

    def revert(self, db, proposal) -> None:
        group = self._group(db, proposal)
        if group is None:
            return
        snap = proposal.snapshot or {}
        group.custom_nutrition_data = snap.get("old_custom_nutrition_data")
        group.custom_nutrition_source = snap.get("old_custom_nutrition_source")
        db.flush()

    def entity_label(self, db, proposal) -> Optional[str]:
        group = self._group(db, proposal)
        return f"规格组「{group.name}」共享营养" if group else None
