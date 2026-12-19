"""拍照读营养成分表（AI vision）：可用性判定、提示词、模型输出解析与归一化。

流程：客户端压缩后的图片 → `complete_with_image`（services/translate/*，provider 由
ai_policy 按 scope 解析）→ 本模块解析 JSON 并归一化 → 前端把结果填进营养编辑器
（**只预填不落库**，由用户核对后走既有的营养保存链路）。

纯函数部分（extract_json / normalize_scan / canonical_*）不依赖 DB 与网络，可单测。
"""
from __future__ import annotations

import json
import math
import re
from typing import Optional

from sqlalchemy.orm import Session

from app.services import ai_policy

SCOPE = ai_policy.SCOPE_NUTRITION_SCAN

# 支持图片输入的 provider（与 meal_composer 的白名单一致；四个通道都实现了
# complete_with_image）。
VISION_PROVIDERS = ("openai", "anthropic", "claude_code", "codex")

# 一次识别最多接收的营养素条数（防止模型把 NRV% 等无关内容全倒进来）
MAX_NUTRIENTS = 40

SYSTEM_PROMPT = """你是食品营养成分表识别助手。用户上传一张预包装食品的营养成分表照片，你要把表里的内容原样转写成 JSON。
规则：
1. 只转写图片里真实印有的数字，不要推算、不要换算单位、不要补充表里没有的项目；看不清或被遮挡的数值填 null，并把项目名写进 unreadable。
2. 表里有多列（如「每 100 g」与「每份」）时，取「每 100 g / 每 100 mL」那一列；没有这一列才取第一列，并把该列的基准写进 basis。
3. basis 是数值对应的基准：amount 为数字，unit 用 g、mL、L、kg、mg 之一；表头写「每份」且给出克数（如「每份（30 g）」）时取该克数；拿不到基准时 amount 填 100、unit 填 g。
4. nutrients 每项的 name 照抄表里的项目名（保留原文，如「能量」「蛋白质」「饱和脂肪（酸）」），value 为纯数字（不带单位），unit 照抄表里的单位写法（如 kJ、kcal、g、mg、μg）。
5. NRV% 一列不用转写；同一项目只输出一次。
6. 图片里没有营养成分表（或不是食品标签）时只输出 {"error": "no_label"}。
只输出一个 JSON 对象，不要 markdown 代码块、不要解释：
{"product_name": "包装上的食品名或 null", "basis": {"amount": 100, "unit": "g"}, "nutrients": [{"name": "能量", "value": 1822, "unit": "kJ"}], "unreadable": []}"""

USER_PROMPT = "请识别这张图片里的营养成分表。"

RETRY_SUFFIX = (
    "\n\n上一次输出不是合法 JSON，或其中没有可识别的营养成分。"
    "请重新仔细查看图片，只输出 JSON 对象。"
)

# 营养成分表（GB 28050）常见项目名 + 进口标签英文 → 与前端定义表一致的稳定 key。
# 查表前先归一化（去空白、全角括号转半角、英文转小写），括注「（酸）」并进正文。
LABEL_TO_KEY = {
    # 能量
    "能量": "energy", "热量": "energy",
    "energy": "energy", "calories": "energy", "calorie": "energy",
    # 宏量营养素
    "蛋白质": "protein", "protein": "protein",
    "脂肪": "fat", "总脂肪": "fat",
    "fat": "fat", "totalfat": "fat",
    "饱和脂肪酸": "saturated_fat",
    "saturatedfat": "saturated_fat", "saturatedfattyacids": "saturated_fat",
    "单不饱和脂肪酸": "monounsaturated_fat", "monounsaturatedfat": "monounsaturated_fat",
    "多不饱和脂肪酸": "polyunsaturated_fat", "polyunsaturatedfat": "polyunsaturated_fat",
    "反式脂肪酸": "trans_fat",
    "transfat": "trans_fat", "fattyacidstotaltrans": "trans_fat",
    "胆固醇": "cholesterol", "cholesterol": "cholesterol",
    "碳水化合物": "carbohydrate", "总碳水化合物": "carbohydrate",
    "carbohydrate": "carbohydrate", "totalcarbohydrate": "carbohydrate",
    "carbs": "carbohydrate",
    "糖": "sugar", "总糖": "sugar", "糖分": "sugar",
    "sugar": "sugar", "sugars": "sugar", "totalsugars": "sugar",
    "膳食纤维": "fiber", "纤维": "fiber",
    "dietaryfiber": "fiber", "fiber": "fiber", "fibre": "fiber", "dietaryfibre": "fiber",
    # 矿物质
    "钠": "sodium", "sodium": "sodium",
    "钾": "potassium", "potassium": "potassium",
    "钙": "calcium", "calcium": "calcium",
    "铁": "iron", "iron": "iron",
    "锌": "zinc", "zinc": "zinc",
    "磷": "phosphorus", "phosphorus": "phosphorus",
    "镁": "magnesium", "magnesium": "magnesium",
    "铜": "copper", "copper": "copper",
    "锰": "manganese", "manganese": "manganese",
    "硒": "selenium", "selenium": "selenium",
    "碘": "iodine", "iodine": "iodine",
    "氟": "fluoride_f", "fluoride": "fluoride_f",
    # 维生素
    "维生素a": "vitamin_a_rae", "维a": "vitamin_a_rae", "va": "vitamin_a_rae",
    "vitamina": "vitamin_a_rae", "retinol": "vitamin_a_rae",
    "维生素c": "vitamin_c", "维c": "vitamin_c", "vc": "vitamin_c",
    "vitaminc": "vitamin_c", "抗坏血酸": "vitamin_c", "ascorbicacid": "vitamin_c",
    "维生素b1": "vitamin_b1", "vb1": "vitamin_b1", "vitaminb1": "vitamin_b1",
    "硫胺素": "vitamin_b1", "thiamin": "vitamin_b1", "thiamine": "vitamin_b1",
    "维生素b2": "vitamin_b2", "vb2": "vitamin_b2", "vitaminb2": "vitamin_b2",
    "核黄素": "vitamin_b2", "riboflavin": "vitamin_b2",
    "维生素b3": "niacin", "vb3": "niacin", "niacin": "niacin", "烟酸": "niacin",
    "维生素b5": "pantothenic_acid", "泛酸": "pantothenic_acid",
    "pantothenicacid": "pantothenic_acid",
    "维生素b6": "vitamin_b6", "vb6": "vitamin_b6", "vitaminb6": "vitamin_b6",
    "维生素b12": "vitamin_b12", "vb12": "vitamin_b12", "vitaminb12": "vitamin_b12",
    "维生素d": "vitamin_d", "vd": "vitamin_d", "vitamind": "vitamin_d",
    "维生素d2": "vitamin_d2", "vitamind2": "vitamin_d2",
    "维生素d3": "vitamin_d3", "vitamind3": "vitamin_d3",
    "维生素e": "vitamin_e", "ve": "vitamin_e", "vitamine": "vitamin_e",
    "生育酚": "vitamin_e", "α-生育酚": "vitamin_e", "tocopherol": "vitamin_e",
    "维生素k": "vitamin_k", "vk": "vitamin_k", "vitamink": "vitamin_k",
    "维生素k1": "vitamin_k1", "vitamink1": "vitamin_k1",
    "维生素k2": "vitamin_k2", "vitamink2": "vitamin_k2",
    "叶酸": "folate", "folate": "folate", "folicacid": "folate",
    "生物素": "biotin", "biotin": "biotin",
    # 其他
    "水分": "water", "water": "water",
    "咖啡因": "caffeine", "caffeine": "caffeine",
}

# 稳定 key → 中文规范名。规范名同时是移动端营养编辑器的行标签词表
# （mobile nutrition_edit_screen.dart 的 _nutrientOptions），改动需同步。
KEY_LABELS = {
    "energy": "能量",
    "protein": "蛋白质",
    "fat": "脂肪",
    "saturated_fat": "饱和脂肪",
    "monounsaturated_fat": "单不饱和脂肪",
    "polyunsaturated_fat": "多不饱和脂肪",
    "trans_fat": "反式脂肪",
    "cholesterol": "胆固醇",
    "carbohydrate": "碳水化合物",
    "sugar": "糖",
    "fiber": "膳食纤维",
    "sodium": "钠",
    "potassium": "钾",
    "calcium": "钙",
    "iron": "铁",
    "zinc": "锌",
    "phosphorus": "磷",
    "magnesium": "镁",
    "copper": "铜",
    "manganese": "锰",
    "selenium": "硒",
    "iodine": "碘",
    "fluoride_f": "氟",
    "vitamin_a_rae": "维生素A",
    "vitamin_c": "维生素C",
    "vitamin_b1": "维生素B1",
    "vitamin_b2": "维生素B2",
    "niacin": "烟酸",
    "pantothenic_acid": "泛酸",
    "vitamin_b6": "维生素B6",
    "vitamin_b12": "维生素B12",
    "vitamin_d": "维生素D",
    "vitamin_d2": "维生素D2",
    "vitamin_d3": "维生素D3",
    "vitamin_e": "维生素E",
    "vitamin_k": "维生素K",
    "vitamin_k1": "维生素K1",
    "vitamin_k2": "维生素K2",
    "folate": "叶酸",
    "biotin": "生物素",
    "water": "水分",
    "caffeine": "咖啡因",
}

# 单位写法 → 规范单位（小写、去空白后查表；µ 统一成 μ）
UNIT_ALIASES = {
    "kj": "kJ", "千焦": "kJ", "千焦耳": "kJ",
    "j": "J", "焦耳": "J",  # 按千分之一折算到 kJ，见 _UNIT_FACTORS
    "kcal": "kcal", "千卡": "kcal", "大卡": "kcal", "千卡路里": "kcal",
    "卡": "kcal", "卡路里": "kcal", "cal": "kcal", "calorie": "kcal", "calories": "kcal",
    "g": "g", "克": "g", "公克": "g", "gram": "g", "grams": "g",
    "mg": "mg", "毫克": "mg",
    "μg": "μg", "ug": "μg", "mcg": "μg", "微克": "μg",
    "kg": "kg", "千克": "kg", "公斤": "kg",
    "ml": "mL", "毫升": "mL",
    "l": "L", "升": "L", "公升": "L",
    "iu": "IU", "国际单位": "IU",
}

# 规范单位 → (目标单位, 系数)：把罕见写法折到编辑器通行的单位
_UNIT_FACTORS = {
    "J": ("kJ", 0.001),
}

# 数值写法（模型偶尔把单位并进 value，如 "8.0g" / "1822kJ"，或带千分位 "1,822"）
_VALUE_WITH_UNIT_RE = re.compile(
    r"^(?P<bound><=|>=|[<>≤≥＜＜]|不高于|不低于|低于|少于|大约|约)?\s*"
    r"(?P<num>[\d.,]+)\s*"
    r"(?P<unit>[A-Za-zμµ]+|克|毫克|微克|千克|公斤|毫升|千焦|千卡|焦耳)?\s*$"
)
_DECIMAL_RE = re.compile(r"^(?:\d+(?:\.\d+)?|\.\d+)$")
# 去掉并写单位后仍没被上面正则吃掉的限定符（如「<0.5克」后的小数）
_BOUND_PREFIXES = ("≤", "<=", "<", "＜", "低于", "不高于", "少于")

# 营养基准可用的单位（质量 / 体积）
BASIS_UNITS = ("g", "mg", "kg", "mL", "L")
_BASIS_TEXT_RE = re.compile(
    r"(?P<num>\d+(?:\.\d+)?)\s*(?P<unit>mg|kg|g|ml|mL|ML|l|L|克|毫克|千克|公斤|毫升|升)"
)


def _norm_label(raw: str) -> str:
    text = (raw or "").strip().lower()
    text = text.replace("（", "(").replace("）", ")").replace(" ", "")
    text = re.sub(r"\s+", "", text)
    return text.replace("(酸)", "酸")


def canonical_nutrient(name: str) -> tuple[Optional[str], Optional[str]]:
    """项目名 → (稳定 key, 中文规范名)；都不认识时返回 (None, None)。"""
    norm = _norm_label(name)
    if not norm:
        return None, None
    key = LABEL_TO_KEY.get(norm)
    if key is None and "(" in norm:
        # 「维生素A（视黄醇当量）」「叶酸（DFE）」等括注：去掉括注再查一次
        key = LABEL_TO_KEY.get(re.sub(r"\([^)]*\)", "", norm))
    if key is None:
        return None, None
    return key, KEY_LABELS.get(key, name.strip())


def _norm_unit(raw) -> str:
    text = str(raw or "").strip().lower().replace(" ", "")
    return text.replace("µ", "μ")


def canonical_unit(raw) -> Optional[str]:
    """单位写法 → 规范单位；不认识返回 None（调用方按「未录入」处理）。"""
    return UNIT_ALIASES.get(_norm_unit(raw))


def _parse_decimal(text: str) -> Optional[float]:
    """小数字符串 → float：千分位（1,822）去逗号，其余逗号当小数点（欧洲标签 8,5）。"""
    if "," in text:
        text = (
            text.replace(",", "")
            if re.match(r"^\d{1,3}(,\d{3})+$", text) else text.replace(",", ".")
        )
    if not _DECIMAL_RE.match(text):
        return None
    try:
        value = float(text)
    except ValueError:
        return None
    return value if math.isfinite(value) else None


def _to_number(raw) -> tuple[Optional[float], Optional[str], Optional[str]]:
    """数值 → (float, 限定符, 并写的单位)。

    支持 "1,822"、"8.0g"（单位并进 value）、"≤0.3"（返回限定符供提示核对）。
    """
    if raw is None or isinstance(raw, bool):
        return None, None, None
    if isinstance(raw, (int, float)):
        value = float(raw)
        return (value, None, None) if math.isfinite(value) else (None, None, None)
    text = str(raw).strip()
    if not text:
        return None, None, None
    match = _VALUE_WITH_UNIT_RE.match(text)
    if match:
        num = match.group("num")
        bound = match.group("bound") or None
        inline_unit = match.group("unit") or None
    else:
        num, bound, inline_unit = text, None, None
        for prefix in _BOUND_PREFIXES:
            if num.startswith(prefix):
                bound = prefix
                num = num[len(prefix):].strip()
                break
    value = _parse_decimal(num or "")
    if value is None:
        return None, None, None
    return value, bound, inline_unit


def extract_json(text) -> Optional[dict]:
    """从模型输出里取出第一个 JSON 对象（容忍 ``` 代码块与前后多余文字）。"""
    if isinstance(text, dict):
        return text
    if not text or not isinstance(text, str):
        return None
    source = text.strip().lstrip("\ufeff")
    try:
        parsed = json.loads(source)
        if isinstance(parsed, dict):
            return parsed
    except ValueError:
        pass
    for candidate in _balanced_objects(source):
        try:
            parsed = json.loads(candidate)
        except ValueError:
            continue
        if isinstance(parsed, dict):
            return parsed
    return None


def _balanced_objects(source: str):
    """按括号配对（跳过字符串内的括号）产出每个顶层 {…} 子串。"""
    for start in (i for i, ch in enumerate(source) if ch == "{"):
        depth = 0
        in_string = False
        escaped = False
        for index in range(start, len(source)):
            char = source[index]
            if in_string:
                if escaped:
                    escaped = False
                elif char == "\\":
                    escaped = True
                elif char == '"':
                    in_string = False
                continue
            if char == '"':
                in_string = True
            elif char == "{":
                depth += 1
            elif char == "}":
                depth -= 1
                if depth == 0:
                    yield source[start:index + 1]
                    break


def _text(raw, limit: int = 100) -> Optional[str]:
    if not isinstance(raw, str):
        return None
    value = re.sub(r"\s+", " ", raw).strip()
    return value[:limit] or None


DEFAULT_BASIS = {"amount": 100.0, "unit": "g"}


def normalize_basis(raw) -> tuple[dict, bool]:
    """模型给的 basis → ({amount, unit}, 是否回落到默认)。支持 {"amount","unit"} 与「每100g」文本。"""
    amount, unit = None, None
    if isinstance(raw, dict):
        amount, _, inline_unit = _to_number(raw.get("amount"))
        unit = canonical_unit(raw.get("unit") or inline_unit)
    elif isinstance(raw, str):
        match = _BASIS_TEXT_RE.search(raw)
        if match:
            amount, _, _ = _to_number(match.group("num"))
            unit = canonical_unit(match.group("unit"))
    if amount is None or amount <= 0 or unit not in BASIS_UNITS:
        return dict(DEFAULT_BASIS), True
    return {"amount": amount, "unit": unit}, False


def normalize_scan(raw: dict) -> dict:
    """模型输出的 JSON → 结构化识别结果。

    返回 {"nutrients": [{key, name, value, unit, raw_name}], "basis": {amount, unit},
    "product_name": str|None, "warnings": [{code, ...params}]}；看不清 / 单位不认识 /
    重复的条目不录入并写进 warnings，由前端按 code 翻译后提示用户手动补。

    warning code：
      value_unreadable {name}            数值无法辨认，未录入
      unit_unknown {name, unit}          单位无法辨认，未录入
      duplicate {name}                   同一项目出现多次，只保留第一处
      bound {name, bound, value}         标注的是「≤ / <」限定值，已按该数录入
      unreadable {name}                  模型声明没识别出来的项目
      basis_fallback {}                  基准无法辨认，已按「每 100 g」填写
    """
    warnings: list[dict] = []
    nutrients: list[dict] = []
    seen: set[str] = set()

    items = raw.get("nutrients")
    for item in (items if isinstance(items, list) else [])[:MAX_NUTRIENTS]:
        if not isinstance(item, dict):
            continue
        name = _text(item.get("name"), limit=40)
        if not name:
            continue
        value, bound, inline_unit = _to_number(item.get("value"))
        if value is None or value < 0:
            warnings.append({"code": "value_unreadable", "name": name})
            continue
        unit_text = item.get("unit")
        # value 与 unit 并在一起写（"1822kJ"）时 unit 字段为空：取并写的单位
        unit = canonical_unit(unit_text or inline_unit)
        if unit is None:
            warnings.append({
                "code": "unit_unknown",
                "name": name,
                "unit": str(unit_text or "") or "",
            })
            continue
        if unit in _UNIT_FACTORS:
            target, factor = _UNIT_FACTORS[unit]
            value, unit = value * factor, target

        key, canonical = canonical_nutrient(name)
        identity = key or f"name:{_norm_label(name)}"
        if identity in seen:
            warnings.append({"code": "duplicate", "name": name})
            continue
        seen.add(identity)

        nutrients.append({
            "key": key,
            "name": canonical or name,
            "value": value,
            "unit": unit,
            "raw_name": name,
        })
        if bound:
            warnings.append({"code": "bound", "name": name, "bound": bound, "value": value})

    unreadable = raw.get("unreadable")
    if isinstance(unreadable, list):
        for entry in unreadable:
            label = _text(entry, limit=40) if not isinstance(entry, dict) else _text(entry.get("name"), limit=40)
            if label:
                warnings.append({"code": "unreadable", "name": label})

    basis, basis_warning = normalize_basis(raw.get("basis"))
    if basis_warning:
        warnings.append({"code": "basis_fallback"})

    return {
        "nutrients": nutrients,
        "basis": basis,
        "product_name": _text(raw.get("product_name")),
        "warnings": warnings,
    }


def scan_availability(db: Session, user) -> dict:
    """当前用户能否使用拍照识别；不可用时给出 reason，可用时附带 creds（含密钥，只在服务端用）。

    reason: scope_disabled（管理员关闭）/ method_rule（用户方式为不使用 AI）/
    not_configured、byok_unavailable（凭据不可用）/ unsupported_provider /
    limit_reached（今日系统 AI 次数已用完）。
    """
    creds = ai_policy.resolve_ai_credentials(db, user, scope=SCOPE)
    method = creds.get("method")
    provider = creds.get("provider")
    info = {
        "available": False,
        "reason": None,
        "method": method,
        "provider": provider if method != "rule" else None,
        # 今日剩余次数（系统 AI 且设了上限时才有；BYOK 不设限）
        "remaining": None,
    }
    if method == "rule":
        info["reason"] = creds.get("reason") or "not_configured"
        return info
    if provider not in VISION_PROVIDERS:
        info["reason"] = "unsupported_provider"
        return info

    # 每日上限只约束系统 AI；BYOK 不设限（remaining 保持 None）
    limit = ai_policy.scope_daily_limit(db, SCOPE, user=user)
    if method == "system_ai" and limit is not None:
        used = ai_policy.count_today_system_ai_usage(db, user.id, SCOPE)
        info["remaining"] = max(limit - used, 0)
        if used >= limit:
            info["reason"] = "limit_reached"
            return info

    info["available"] = True
    info["creds"] = creds
    return info
