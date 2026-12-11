"""相似商品检测：用于录入时提示「可能是同一商品 / 同规格组 / 重复项」。只读，不调外部 API。"""
import re
from difflib import SequenceMatcher
from typing import Iterable, List, Optional

from sqlalchemy.orm import Session, joinedload

from app.models.product_entity import Product
from app.services import product_barcode_service as barcode_svc

_SPEC_RE = re.compile(
    r"(\d+(?:\.\d+)?)\s*(kg|g|ml|l|毫升|克|千克|升|袋|包|盒|瓶|罐|枚|个|片|抽|提|箱)",
    re.IGNORECASE,
)


def normalize_name(name: Optional[str]) -> str:
    text = (name or "").strip().lower()
    text = re.sub(r"[\s\-_/\\,，。.、()（）\[\]【】]+", "", text)
    return text


def strip_spec(name: Optional[str]) -> str:
    text = normalize_name(name)
    return _SPEC_RE.sub("", text)


def _ratio(a: str, b: str) -> float:
    if not a or not b:
        return 0.0
    return SequenceMatcher(None, a, b).ratio()


def find_similar(
    db: Session,
    name: Optional[str] = None,
    ingredient_id: Optional[int] = None,
    barcode: Optional[str] = None,
    exclude_product_id: Optional[int] = None,
    limit: int = 8,
) -> List[dict]:
    name = (name or "").strip()
    barcode = (barcode or "").strip()
    if not name and not barcode and not ingredient_id:
        return []

    products = (
        db.query(Product)
        .options(joinedload(Product.ingredient), joinedload(Product.spec_group))
        .filter(Product.is_active == True)  # noqa: E712
        .all()
    )
    barcode_map = barcode_svc.barcode_map_for_products(db, products)
    norm_name = normalize_name(name)
    spec_stripped = strip_spec(name)

    results = []
    for product in products:
        if exclude_product_id and product.id == exclude_product_id:
            continue
        codes = barcode_map.get(product.id, [])
        reasons = []
        score = 0.0

        if barcode and barcode in codes:
            score = 1.0
            reasons.append("barcode")

        prod_norm = normalize_name(product.name)
        prod_stripped = strip_spec(product.name)
        if name:
            if norm_name and prod_norm == norm_name:
                score = max(score, 0.98)
                reasons.append("same_name")
            elif spec_stripped and prod_stripped and spec_stripped == prod_stripped:
                score = max(score, 0.94)
                reasons.append("same_spec_name")
            else:
                for alias in (product.aliases or []):
                    if normalize_name(alias) == norm_name:
                        score = max(score, 0.95)
                        reasons.append("alias")
                        break
                ratio = max(
                    _ratio(norm_name, prod_norm),
                    _ratio(spec_stripped, prod_stripped),
                )
                if ratio >= 0.6:
                    score = max(score, round(ratio * 0.88, 4))
                    reasons.append("similar_name")

        if ingredient_id and product.ingredient_id == ingredient_id:
            score = min(1.0, score + 0.08)
            reasons.append("same_ingredient")
        if product.spec_group_id and ingredient_id and product.ingredient_id == ingredient_id:
            reasons.append("same_group")

        if score <= 0 and not reasons:
            continue
        if name and score < 0.6 and "same_ingredient" not in reasons:
            continue
        if not name and not barcode:
            continue

        actions = ["open"]
        if barcode and "barcode" in reasons:
            actions = ["use_existing", "open"]
        else:
            if "same_name" in reasons or "same_spec_name" in reasons:
                actions = ["join_group", "merge", "open"]
            elif "similar_name" in reasons:
                actions = ["join_group", "open"]
            if barcode:
                # 带条码查相似（扫码未命中后新建）：这个商品名下还没有该条码，
                # 可以直接把条码追加给它（同一个商品只是条码不同）
                actions = ["append_barcode", *actions]

        group = product.spec_group
        results.append({
            "id": product.id,
            "name": product.name,
            "ingredient_id": product.ingredient_id,
            "ingredient_name": product.ingredient.name if product.ingredient else None,
            "barcodes": codes,
            "spec_group_id": product.spec_group_id,
            "spec_group_name": group.name if group is not None else None,
            "score": round(score, 4),
            "reasons": reasons,
            "actions": actions,
        })

    results.sort(key=lambda item: (-item["score"], item["id"]))
    return results[: max(1, min(limit, 20))]
