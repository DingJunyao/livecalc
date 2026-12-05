"""商品规格组执行器：组名编辑/删除走审核；删除前要求无活跃成员。"""
from typing import Optional

from app.models.product_entity import Product
from app.models.product_spec_group import ProductSpecGroup
from app.services.proposals.base import ApplyResult, ProposalExecutor
from app.services.proposals.executors._crud_base import _json_safe
from app.services import product_spec_group_service as group_svc
from app.core.exceptions import LocalizedHTTPException


class ProductSpecGroupExecutor(ProposalExecutor):
    entity_type = "product_spec_group"

    def _group(self, db, proposal):
        eid = proposal.entity_id
        return db.query(ProductSpecGroup).get(eid) if eid else None

    def validate(self, db, proposal) -> None:
        group = self._group(db, proposal)
        if group is None or not group.is_active:
            raise LocalizedHTTPException(status_code=404, message="规格组不存在或已删除")
        if proposal.action == "update":
            name = ((proposal.payload or {}).get("name") or "").strip()
            if not name:
                raise LocalizedHTTPException(status_code=400, message="规格组名称不能为空")
            dup = (
                db.query(ProductSpecGroup)
                .filter(
                    ProductSpecGroup.ingredient_id == group.ingredient_id,
                    ProductSpecGroup.name == name,
                    ProductSpecGroup.is_active == True,  # noqa: E712
                    ProductSpecGroup.id != group.id,
                )
                .first()
            )
            if dup is not None:
                raise LocalizedHTTPException(status_code=400, message="同原料下已存在同名规格组")
        elif proposal.action == "delete":
            # 解散：允许有成员，apply 时恢复/派发营养
            pass
        else:
            raise LocalizedHTTPException(status_code=400, message="规格组仅支持 update/delete 提议")

    def build_snapshot(self, db, proposal) -> dict:
        group = self._group(db, proposal)
        if group is None:
            return {}
        snap = {c.name: _json_safe(getattr(group, c.name)) for c in group.__table__.columns}
        if proposal.action == "delete":
            members = db.query(Product).filter(
                Product.spec_group_id == group.id,
                Product.is_active == True,  # noqa: E712
            ).all()
            snap["_members"] = [
                {
                    "id": p.id,
                    "spec_group_id": p.spec_group_id,
                    "custom_nutrition_data": _json_safe(p.custom_nutrition_data),
                    "custom_nutrition_source": p.custom_nutrition_source,
                    "pre_group_custom_nutrition_data": _json_safe(p.pre_group_custom_nutrition_data),
                    "pre_group_custom_nutrition_source": p.pre_group_custom_nutrition_source,
                }
                for p in members
            ]
        return snap

    def preview(self, db, proposal) -> dict:
        group = self._group(db, proposal)
        return {"spec_group_id": proposal.entity_id, "name": group.name if group else None}

    def apply(self, db, proposal) -> ApplyResult:
        group = self._group(db, proposal)
        if group is None:
            raise LocalizedHTTPException(status_code=404, message="规格组不存在")
        snapshot = {c.name: _json_safe(getattr(group, c.name)) for c in group.__table__.columns}
        if proposal.action == "update":
            name = ((proposal.payload or {}).get("name") or "").strip()
            group.name = name
            group.updated_by = (proposal.payload or {}).get("updated_by")
            db.flush()
            return ApplyResult(snapshot=snapshot, revert_payload={"restore": snapshot},
                               summary=f"已更新规格组 {group.id}")
        member_snapshots = group_svc.dissolve_group(
            db, group, (proposal.payload or {}).get("updated_by")
        )
        snapshot["_members"] = [
            {**snap, "_product_id": snap.get("_product_id")} for snap in member_snapshots
        ]
        db.flush()
        return ApplyResult(
            snapshot=snapshot,
            revert_payload={"restore_active": True, "_members": member_snapshots},
            summary=f"已解散规格组 {group.id}（{len(member_snapshots)} 个成员）",
        )

    def revert(self, db, proposal) -> None:
        group = self._group(db, proposal)
        if group is None:
            return
        rp = proposal.revert_payload or {}
        snap = proposal.snapshot or {}
        if rp.get("restore"):
            for key, value in rp["restore"].items():
                setattr(group, key, value)
        if rp.get("restore_active"):
            group.is_active = True
        if rp.get("_members"):
            group_svc.revert_dissolve(db, group, rp["_members"], snap)
            return
        db.flush()

    def entity_label(self, db, proposal) -> Optional[str]:
        group = self._group(db, proposal)
        return f"规格组「{group.name}」" if group else None
