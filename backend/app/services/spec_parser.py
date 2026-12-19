"""商品名称规格解析：从「菠菜 300g」「牛奶 250ml」提取净含量/包装量。

相似度服务的 _SPEC_RE 只负责「剥掉」规格后缀做对比；本模块做正向提取，
供新增商品表单的规格预览与记价默认数量预填使用。两端（web/mobile）
各有一份同族实现，改动时需同步：
- frontend/src/utils/specParser.ts
- mobile/lib/shared/utils/spec_parser.dart
"""
import re
from typing import List, Optional, Tuple

# 与 product_similarity._SPEC_RE 同族，另含市制（斤/两）；IGNORECASE 覆盖 KG/ML 等大写
_SPEC_RE = re.compile(
    r"(\d+(?:\.\d+)?)\s*(kg|克|千克|g|毫升|升|ml|l|斤|两|袋|包|盒|瓶|罐|枚|个|片|抽|提|箱)",
    re.IGNORECASE,
)

# 解析出的单位名 → units 表标准名（供落库 spec_unit_id 时对号）
_CANONICAL_UNIT_NAMES = {
    "g": "g",
    "克": "g",
    "kg": "kg",
    "千克": "kg",
    "ml": "mL",
    "毫升": "mL",
    "l": "L",
    "升": "L",
    "斤": "斤",
    "两": "两",
    "袋": "袋",
    "包": "包",
    "盒": "盒",
    "瓶": "瓶",
    "罐": "罐",
    "枚": "枚",
    "个": "个",
    "片": "片",
    "抽": "抽",
    "提": "提",
    "箱": "箱",
}


def parse_specs(name: Optional[str]) -> List[Tuple[float, str]]:
    """按出现顺序返回名称中全部规格 (数量, units 表标准单位名)。

    「500mg」这类非食品规格单位不会命中（mg 不在单位表里）。
    """
    text = name or ""
    results: List[Tuple[float, str]] = []
    for match in _SPEC_RE.finditer(text):
        amount = float(match.group(1))
        unit = _CANONICAL_UNIT_NAMES.get(match.group(2).lower())
        if unit:
            results.append((amount, unit))
    return results


def primary_spec(name: Optional[str]) -> Optional[Tuple[float, str]]:
    """主规格：规格惯例写在名称尾部，取最后一个匹配。"""
    specs = parse_specs(name)
    return specs[-1] if specs else None
