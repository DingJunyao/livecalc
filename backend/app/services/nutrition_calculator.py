"""
营养计算引擎

基于 USDA 营养数据和 NRV（营养素参考值）百分比进行计算
"""

from typing import Dict, List, Optional, Tuple
from sqlalchemy.orm import Session
from decimal import Decimal
from app.models.nutrition_data import NutritionData, NRVStandard
from app.models.nutrition import Ingredient
from app.models.recipe import Recipe, RecipeIngredient
from app.models.product_entity import Product
from app.models.mixins import NutritionMixin


# ==================== 中国 GB 28050 NRV 计算（模块级，供 matcher 等复用） ====================
# 核心营养素中文名 → (NRV 参考值, 单位)
NRV_REF = {
    "能量": (2000, "kcal"),
    "蛋白质": (60, "g"),
    "脂肪": (60, "g"),
    "碳水化合物": (300, "g"),
    "膳食纤维": (25, "g"),
    "钙": (800, "mg"),
    "铁": (15, "mg"),
    "钠": (2000, "mg"),
    "钾": (2000, "mg"),
    "维生素A": (800, "μg"),
    "维生素C": (100, "mg"),
    "维生素B1": (1.2, "mg"),
    "维生素B2": (1.4, "mg"),
    "维生素B12": (2.4, "μg"),
    "维生素D": (5, "μg"),
    "维生素E": (14, "mg"),
    "维生素K": (80, "μg"),
}

# 原始单位 → 规范单位 的别名归一（小写化 + 常见写法）
_NRV_UNIT_ALIASES = {
    "kcal": "kcal", "kcalories": "kcal", "calories": "kcal", "cal": "kcal",
    "kj": "kJ", "kilojoule": "kJ", "kilojoules": "kJ",
    "g": "g", "gram": "g", "grams": "g", "gm": "g",
    "mg": "mg", "milligram": "mg", "milligrams": "mg",
    "ug": "μg", "mcg": "μg", "µg": "μg", "μg": "μg",
    "microgram": "μg", "micrograms": "μg",
}

# 规范单位 → NRV 单位 的换算系数（值乘以该系数）
_NRV_UNIT_FACTOR = {
    ("kJ", "kcal"): 1.0 / 4.184,
    ("mg", "g"): 0.001,
    ("μg", "g"): 0.000001,
    ("g", "mg"): 1000,
    ("μg", "mg"): 0.001,
    ("g", "μg"): 1000000,
    ("mg", "μg"): 1000,
}


def _norm_nrv_unit(unit: str) -> str:
    """原始单位字符串 → NRV 计算用规范单位（小写 + 别名归一）。"""
    u = (unit or "").strip().lower()
    return _NRV_UNIT_ALIASES.get(u, u)


def calc_nrv_pct(display_name: str, value: float, unit: str) -> Optional[float]:
    """按中国 GB 28050 标准计算 NRV 百分比。

    Returns: 百分比数值（保留 2 位）；无标准 / 值非正 / 单位无法换算时返回 None。
    """
    ref = NRV_REF.get(display_name)
    try:
        v = float(value or 0)
    except (TypeError, ValueError):
        return None
    if not ref or v <= 0:
        return None
    nrv_value, nrv_unit = ref
    u = _norm_nrv_unit(unit)
    if u != nrv_unit:
        factor = _NRV_UNIT_FACTOR.get((u, nrv_unit))
        if factor is None:
            return None
        v = v * factor
    if nrv_value <= 0:
        return None
    return round(v / nrv_value * 100, 2)


class NutritionCalculator:
    """
    营养计算器

    提供基于 NRV 百分比的营养计算功能
    """

    # 核心营养素列表
    CORE_NUTRIENTS = [
        "energy", "protein", "fat", "carbohydrate", "fiber",
        "calcium", "iron", "sodium", "potassium",
        "vitamin_a_rae", "vitamin_c", "vitamin_b1", "vitamin_b2",
        "vitamin_b12", "vitamin_d", "vitamin_e", "vitamin_k"
    ]

    # 营养素显示名称（英文键名到中文显示名称的映射）
    NUTRIENT_NAMES = {
        # 核心营养素
        "energy": "能量",
        "protein": "蛋白质",
        "fat": "脂肪",
        "carbohydrate": "碳水化合物",
        "fiber": "膳食纤维",

        # 矿物质
        "calcium": "钙",
        "iron": "铁",
        "sodium": "钠",
        "potassium": "钾",
        "magnesium": "镁",
        "phosphorus": "磷",
        "zinc": "锌",
        "copper": "铜",
        "manganese": "锰",
        "selenium": "硒",

        # 维生素
        "vitamin_a_rae": "维生素A",
        "vitamin_a_iu": "维生素A",
        "vitamin_c": "维生素C",
        "vitamin_b1": "维生素B1",
        "vitamin_b2": "维生素B2",
        "vitamin_b3": "维生素B3（烟酸）",
        "niacin": "维生素B3（烟酸）",
        "vitamin_b5": "维生素B5（泛酸）",
        "pantothenic_acid": "维生素B5（泛酸）",
        "vitamin_b6": "维生素B6",
        "vitamin_b12": "维生素B12",
        "vitamin_b_12_added": "维生素B12（强化）",
        "vitamin_d": "维生素D",
        "vitamin_e": "维生素E",
        "vitamin_e_added": "维生素E（强化）",
        "vitamin_k": "维生素K",
        "folate": "叶酸",
        "folate_dfe": "叶酸",
        "folate_food": "叶酸",
        "folic_acid": "叶酸",
        "choline_total": "胆碱",
        "biotin": "生物素",

        # 脂肪酸
        "saturated_fat": "饱和脂肪",
        "monounsaturated_fat": "单不饱和脂肪",
        "polyunsaturated_fat": "多不饱和脂肪",
        "cholesterol": "胆固醇",
        "fatty_acids_total_trans": "反式脂肪酸",
        "fatty_acids_total_trans_monoenoic": "单烯反式脂肪酸",
        "fatty_acids_total_trans_polyenoic": "多烯反式脂肪酸",

        # 糖 / 反式脂肪（编辑器保存键；USDA 导入键 total_sugars /
        # fatty_acids_total_trans 仍在下方糖类/脂肪酸区）
        "sugar": "糖",
        "trans_fat": "反式脂肪",

        # 饱和脂肪酸（具体）
        "sfa_4:0": "丁酸",
        "sfa_6:0": "己酸",
        "sfa_8:0": "辛酸",
        "sfa_10:0": "癸酸",
        "sfa_12:0": "月桂酸",
        "sfa_14:0": "肉豆蔻酸",
        "sfa_15:0": "十五烷酸",
        "sfa_16:0": "棕榈酸",
        "sfa_17:0": "十七烷酸",
        "sfa_18:0": "硬脂酸",
        "sfa_20:0": "花生酸",
        "sfa_22:0": "山嵛酸",
        "sfa_24:0": "木焦油酸",

        # 单不饱和脂肪酸
        "mufa_14:1": "肉豆蔻油酸",
        "mufa_15:1": "十五碳烯酸",
        "mufa_16:1": "棕榈油酸",
        "mufa_16:1_c": "顺式-棕榈油酸",
        "mufa_17:1": "十七碳烯酸",
        "mufa_18:1": "油酸",
        "mufa_18:1_c": "顺式-油酸",
        "mufa_20:1": "二十碳烯酸",
        "mufa_22:1": "二十二碳烯酸",
        "mufa_22:1_c": "顺式-二十二碳烯酸",
        "mufa_24:1_c": "顺式-二十四碳烯酸",

        # 多不饱和脂肪酸
        "pufa_18:2": "亚油酸",
        "pufa_18:2_clas": "共轭亚油酸",
        "pufa_18:2_n_6_cc": "顺式-亚油酸",
        "pufa_18:3": "亚麻酸",
        "pufa_18:3_n_3_ccc_(ala)": "α-亚麻酸",
        "pufa_18:3_n_6_ccc": "γ-亚麻酸",
        "pufa_18:4": "十八碳四烯酸",
        "pufa_20:2_n_6_cc": "二十碳二烯酸",
        "pufa_20:3": "二十碳三烯酸",
        "pufa_20:3_n_3": "二十碳三烯酸",
        "pufa_20:3_n_6": "二高-γ-亚麻酸",
        "pufa_20:4": "花生四烯酸",
        "pufa_20:5_n_3_(epa)": "二十碳五烯酸",
        "pufa_22:4": "二十二碳四烯酸",
        "pufa_22:5_n_3_(dpa)": "二十二碳五烯酸",
        "pufa_22:6_n_3_(dha)": "二十二碳六烯酸",

        # 反式脂肪酸
        "tfa_16:1_t": "反式-棕榈油酸",
        "tfa_18:1_t": "反式-油酸",
        "tfa_18:2_t_not_further_defined": "反式-亚油酸",
        "tfa_22:1_t": "反式-二十二碳烯酸",

        # 糖类
        "total_sugars": "总糖",
        "sucrose": "蔗糖",
        "glucose": "葡萄糖",
        "fructose": "果糖",
        "galactose": "半乳糖",
        "lactose": "乳糖",
        "maltose": "麦芽糖",
        "starch": "淀粉",

        # 其他
        "water": "水分",
        "ash": "灰分",
        "alcohol_ethyl": "酒精",
        "caffeine": "咖啡因",
        "theobromine": "可可碱",
        "retinol": "视黄醇",

        # 类胡萝卜素
        "carotene_alpha": "α-胡萝卜素",
        "carotene_beta": "β-胡萝卜素",
        "cryptoxanthin_beta": "β-隐黄质",
        "lycopene": "番茄红素",
        "lutein_+_zeaxanthin": "叶黄素和玉米黄质",

        # 维生素E相关
        "tocopherol_alpha": "α-生育酚",
        "tocopherol_beta": "β-生育酚",
        "tocopherol_gamma": "γ-生育酚",
        "tocopherol_delta": "δ-生育酚",
        "tocotrienol_alpha": "α-生育三烯酚",
        "tocotrienol_beta": "β-生育三烯酚",
        "tocotrienol_gamma": "γ-生育三烯酚",
        "tocotrienol_delta": "δ-生育三烯酚",

        # 维生素D相关
        "vitamin_d_(d2_+_d3)_international_units": "维生素D",
        "vitamin_d2_(ergocalciferol)": "维生素D2（麦角钙化醇）",
        "vitamin_d3_(cholecalciferol)": "维生素D3（胆钙化醇）",

        # 维生素K相关
        "vitamin_k_(dihydrophylloquinone)": "维生素K1（二氢叶绿醌）",
        "vitamin_k_(menaquinone_4)": "维生素K2（甲萘醌-4）",

        # 矿物质
        "fluoride_f": "氟",

        # 氨基酸
        "alanine": "丙氨酸",
        "arginine": "精氨酸",
        "aspartic_acid": "天冬氨酸",
        "cystine": "胱氨酸",
        "glutamic_acid": "谷氨酸",
        "glycine": "甘氨酸",
        "histidine": "组氨酸",
        "hydroxyproline": "羟脯氨酸",
        "isoleucine": "异亮氨酸",
        "leucine": "亮氨酸",
        "lysine": "赖氨酸",
        "methionine": "蛋氨酸",
        "phenylalanine": "苯丙氨酸",
        "proline": "脯氨酸",
        "serine": "丝氨酸",
        "threonine": "苏氨酸",
        "tryptophan": "色氨酸",
        "tyrosine": "酪氨酸",
        "valine": "缬氨酸",

        # 植物固醇
        "beta_sitosterol": "β-谷甾醇",
        "campesterol": "菜油固醇",
        "stigmasterol": "豆固醇",
        "phytosterols": "植物固醇",

        # 其他脂肪酸
        "mufa_18:1_11_t_(18:1t_n_7)": "反式-11-油酸",
        "pufa_18:2_i": "亚油酸异构体",
        "pufa_18:3i": "亚麻酸异构体",
        "pufa_21:5": "二十一碳五烯酸",
        "tfa_18:2_tt": "反式-亚油酸二反式异构体",
        "sfa_13:0": "十三烷酸",

        # 其他
        "betaine": "甜菜碱"
    }

    def __init__(self, db: Session):
        self.db = db

    def calculate_ingredient_nutrition(
        self,
        ingredient_id: int,
        quantity: float = 100.0,
        unit: str = "g"
    ) -> Optional[Dict]:
        """
        计算指定数量食材的营养成分

        Args:
            ingredient_id: 食材 ID
            quantity: 数量
            unit: 单位

        Returns:
            计算后的营养数据
        """
        # 优先级：custom > usda_import / usda_manual_match > 其他已验证
        from app.models.mixins import NutritionMixin
        nutrition = NutritionMixin.get_best_nutrition_data(self.db, ingredient_id)

        # 转换单位到基准单位（g 或 ml）
        base_quantity = self._convert_to_base(quantity, unit, ingredient_id)

        if not nutrition:
            # 原料自己没有任何营养数据：整表从关联商品的自定义营养加权平均带出
            # （每 100 g，再按请求量缩放）；商品也没有营养时保持 None（404 不变）。
            fallback = self._products_weighted_average_nutrients(ingredient_id, own_keys=None)
            if not fallback:
                return None
            scale_factor = base_quantity / 100.0 if base_quantity else 0.0
            structured = {
                "core_nutrients": self._core_entries_for(fallback),
                "all_nutrients": dict(fallback),
                "nutrient_details": dict(fallback),
            }
            return {
                "ingredient_id": ingredient_id,
                "quantity": quantity,
                "unit": unit,
                "base_quantity": base_quantity,
                "nutrition": self._calculate_scaled_nutrients(structured, scale_factor),
            }

        # 计算缩放比例：基准也折算成克当量（基准可以是 mL、斤，或该原料的
        # 自定义单位，如「1 袋 = 250 g」），与请求量同一套换算。
        reference_base = self._reference_base_amount(nutrition, ingredient_id)
        scale_factor = base_quantity / reference_base if reference_base else 0.0

        # 原料缺项的营养素：从关联商品的自定义营养加权平均回填（每 100 g 折算
        # 到原料自己的基准再统一缩放）。「没有记录」与「记录为 0」是两回事：
        # 只有原料确实没记的营养素才会回填。
        structured = self._ensure_structured(nutrition.nutrients)
        own_keys = {
            self._canonical_nutrient_key(key)
            for key in (structured.get("all_nutrients") or {}).keys()
        }
        fallback = self._products_weighted_average_nutrients(ingredient_id, own_keys=own_keys)
        if fallback:
            # 回填值是每 100 g 口径 → 折到原料基准，与自身营养同一缩放比
            to_reference = reference_base / 100.0 if reference_base else 0.0
            scaled_fallback = {
                key: {**info, "value": round(info["value"] * to_reference, 6)}
                for key, info in fallback.items()
            }
            structured = {
                **structured,
                "core_nutrients": {
                    **(structured.get("core_nutrients") or {}),
                    **self._core_entries_for(scaled_fallback),
                },
                "all_nutrients": {
                    **(structured.get("all_nutrients") or {}),
                    **scaled_fallback,
                },
                "nutrient_details": {
                    **(structured.get("nutrient_details") or {}),
                    **scaled_fallback,
                },
            }

        # 计算各营养素的值
        calculated_nutrients = self._calculate_scaled_nutrients(
            structured,
            scale_factor
        )

        return {
            "ingredient_id": ingredient_id,
            "quantity": quantity,
            "unit": unit,
            "base_quantity": base_quantity,
            "nutrition": calculated_nutrients
        }

    def calculate_recipe_nutrition(
        self,
        recipe_id: int,
        servings: Optional[int] = None
    ) -> Optional[Dict]:
        """
        计算菜谱的营养成分

        Args:
            recipe_id: 菜谱 ID
            servings: 份数（如果为 None，使用菜谱默认份数）

        Returns:
            计算后的营养数据
        """
        # 获取菜谱
        recipe = self.db.query(Recipe).filter(Recipe.id == recipe_id).first()
        if not recipe:
            return None

        # 使用指定的份数或默认份数
        servings = servings or recipe.servings or 1

        # 获取菜谱的所有原料
        recipe_ingredients = self.db.query(RecipeIngredient).filter(
            RecipeIngredient.recipe_id == recipe_id
        ).all()

        if not recipe_ingredients:
            return None

        # 累计所有原料的营养成分
        total_nutrition = {
            "core_nutrients": {},
            "all_nutrients": {},
            "nrp_totals": {}
        }

        ingredient_details = []

        for ri in recipe_ingredients:
            # 解析原料数量
            quantity = self._parse_quantity(ri.quantity, ri.quantity_range)

            if quantity is None:
                continue

            unit = ri.unit.abbreviation if ri.unit else "g"

            # 计算该原料的营养成分
            ingredient_nutrition = self.calculate_ingredient_nutrition(
                ri.ingredient_id,
                quantity,
                unit
            )

            if not ingredient_nutrition:
                continue

            # 累加到总营养
            self._accumulate_nutrients(
                total_nutrition,
                ingredient_nutrition["nutrition"]
            )

            # 记录原料详情
            ingredient_details.append({
                "ingredient_id": ri.ingredient_id,
                "ingredient_name": ri.ingredient.name if ri.ingredient else "未知",
                "quantity": quantity,
                "unit": unit,
                "nutrition": ingredient_nutrition["nutrition"]
            })

        # 计算每份营养
        per_serving_nutrition = self._calculate_per_serving(
            total_nutrition,
            servings
        )

        return {
            "recipe_id": recipe_id,
            "recipe_name": recipe.name,
            "total_nutrition": total_nutrition,
            "per_serving_nutrition": per_serving_nutrition,
            "servings": servings,
            "ingredient_details": ingredient_details
        }

    def calculate_product_nutrition(
        self,
        product_id: int,
        quantity: Optional[float] = None,
        unit: Optional[str] = None
    ) -> Optional[Dict]:
        """
        计算商品的营养成分

        使用 NutritionMixin 合并商品自定义营养值和食材层级 fallback 值：
        1. 商品有自定义值 → 使用商品的值
        2. 商品无自定义值 → 沿食材 fallback 链向上查找
        3. 没有找到 → 视为未定义

        Args:
            product_id: 商品 ID
            quantity: 数量（如果为 None，使用默认 100g）
            unit: 单位（如果为 None，使用默认 "g"）

        Returns:
            计算后的营养数据
        """
        # 获取商品
        product = self.db.query(Product).filter(Product.id == product_id).first()
        if not product:
            return None

        # 默认值
        if quantity is None:
            quantity = 100.0
        if unit is None:
            unit = "g"

        # 获取商品的有效营养覆盖：商品独立营养 > 规格组共享营养
        # SQLite JSON 列可能返回字符串，需要反序列化
        import json as _json
        from app.services.product_nutrition_resolver import resolve_product_own_nutrition
        custom_data, _nutrition_source = resolve_product_own_nutrition(product)
        if isinstance(custom_data, str):
            try:
                custom_data = _json.loads(custom_data)
            except (TypeError, ValueError):
                custom_data = None

        # 获取关联的食材
        ingredient = None
        if product.ingredient_id:
            ingredient = self.db.query(Ingredient).filter(
                Ingredient.id == product.ingredient_id
            ).first()

        # 使用 NutritionMixin 合并营养数据
        merged_nutrients, sources = NutritionMixin.merge_nutrition_data(
            self.db,
            custom_data,
            ingredient,
            self._get_nutrition_template()
        )

        # 营养基准（「每 X 单位」）：商品自定义值优先，其次继承关联原料的基准。
        reference_amount, reference_unit = self._product_reference(
            custom_data, ingredient
        )

        # 转换为前端组件期望的格式
        # merged_nutrients 是扁平格式: { "能量": {...}, "蛋白质": {...}, "calcium": {...}, ... }
        # 需要转换为: { core_nutrients: {...}, all_nutrients: {...}, nrp_totals: {...} }
        core_nutrient_names = {"能量", "蛋白质", "脂肪", "碳水化合物", "膳食纤维",
                              "钙", "铁", "钠", "钾", "维生素A", "维生素C",
                              "维生素B1", "维生素B2", "维生素D", "维生素E", "维生素K", "维生素B12"}

        core_nutrients = {}
        all_nutrients = {}
        nrp_totals = {}

        for key, value in merged_nutrients.items():
            if isinstance(value, dict) and 'value' in value:
                display_name = self.NUTRIENT_NAMES.get(key, key)
                nut_value = float(value.get('value', 0) or 0)
                nut_unit = value.get('unit', '')

                # 重新计算 NRV（值可能被商品覆盖过，原料的 NRV 已过时）
                nrp = calc_nrv_pct(display_name, nut_value, nut_unit)
                if nrp is not None:
                    value = dict(value)
                    value['nrp_pct'] = nrp
                    value['standard'] = '中国GB标准'

                all_nutrients[display_name] = value

                if display_name in core_nutrient_names:
                    core_nutrients[display_name] = value
                    if nrp is not None:
                        nrp_totals[display_name] = nrp

        # 格式化返回数据
        return {
            "product_id": product_id,
            "product_name": product.name,
            "ingredient_id": product.ingredient_id,
            "ingredient_name": ingredient.name if ingredient else None,
            "quantity": quantity,
            "unit": unit,
            "source": "merged",
            "nutrition": {
                "core_nutrients": core_nutrients,
                "all_nutrients": all_nutrients,
                "nrp_totals": nrp_totals
            },
            "nutrition_sources": sources,
            "custom_nutrition_data": custom_data,
            # 与原料营养响应同名的基准字段（「每 X 单位」），前端据此回显/回填
            "reference_amount": reference_amount,
            "reference_unit": reference_unit,
        }

    def _product_reference(
        self, custom_data: Optional[dict], ingredient
    ) -> tuple[float, str]:
        """商品营养基准：商品自定义值优先，其次继承关联原料的基准，最后 100/g。"""
        if isinstance(custom_data, dict):
            raw_amount = custom_data.get("reference_amount")
            if raw_amount is not None:
                try:
                    amount = float(raw_amount)
                except (TypeError, ValueError):
                    amount = 0.0
                if amount > 0:
                    unit = str(custom_data.get("reference_unit") or "").strip()
                    return amount, unit or "g"

        if ingredient is not None:
            from app.models.mixins import NutritionMixin
            row = NutritionMixin.get_best_nutrition_data(self.db, ingredient.id)
            if row is not None:
                try:
                    amount = float(row.reference_amount or 100.0)
                except (TypeError, ValueError):
                    amount = 100.0
                if amount > 0:
                    unit = str(row.reference_unit or "").strip()
                    return amount, unit or "g"

        return 100.0, "g"

    def _get_nutrition_template(self) -> dict:
        """
        获取营养素模板，定义需要包含的核心营养素

        Returns:
            营养素模板字典
        """
        return {
            "能量": {"unit": "kcal"},
            "蛋白质": {"unit": "g"},
            "脂肪": {"unit": "g"},
            "碳水化合物": {"unit": "g"},
            "膳食纤维": {"unit": "g"},
            "钙": {"unit": "mg"},
            "铁": {"unit": "mg"},
            "钠": {"unit": "mg"},
            "钾": {"unit": "mg"},
            "维生素A": {"unit": "μg"},
            "维生素C": {"unit": "mg"},
            "维生素B1": {"unit": "mg"},
            "维生素B2": {"unit": "mg"},
            "维生素D": {"unit": "μg"},
            "维生素E": {"unit": "mg"},
            "维生素K": {"unit": "μg"}
        }

    def _convert_to_base(
        self, quantity: float, unit: str, ingredient_id: Optional[int] = None
    ) -> float:
        """
        转换单位为克当量

        有实体上下文时走 UnitConversionService：质量/体积经 si_factor 与实体
        密度链（支持"1瓶=500mL"这类体积语义自定义单位）；计数单位用实体覆盖
        或 piece_weight，无任何单件重量数据时返回 0（与 recipe_service 营养
        口径一致，避免按默认 100g/个 高估）。无实体上下文或单位不在单位表中
        时回退旧转换表。
        """
        from app.services.unit_conversion_service import (
            UnitConversionService,
            _get_piece_weight_kg,
        )

        quantity_decimal = Decimal(str(quantity))
        if ingredient_id is not None:
            ucs = UnitConversionService(self.db)
            unit_obj = ucs.get_unit_by_abbr(unit)
            if unit_obj is not None and unit_obj.unit_type == "count":
                # default_kg=None：无覆盖且无 piece_weight 时返回 None 而非 100g 默认估算
                piece_kg = _get_piece_weight_kg(
                    ucs, "ingredient", ingredient_id, unit, None
                )
                if piece_kg is None:
                    return 0.0
                return float(piece_kg * quantity_decimal * Decimal("1000"))
            result = ucs.convert(
                quantity_decimal, unit, "g",
                entity_type="ingredient", entity_id=ingredient_id,
            )
            if result is not None:
                return float(result[0])

        from app.utils.unit_converter import convert_to_standard

        converted_quantity, standard_unit = convert_to_standard(quantity_decimal, unit)

        # 转换为标准单位后再转换为克或毫升（ml 与 g 按 1:1 处理）
        if standard_unit in ["g", "ml"]:
            return float(converted_quantity)
        else:
            # 其他单位不转换
            return quantity

    def _reference_base_amount(
        self, nutrition, ingredient_id: Optional[int] = None
    ) -> float:
        """把营养基准（「每 X 单位」）折算成克当量，供缩放使用。

        reference_unit 可以是全局单位缩写（g/mL/斤…），也可以是该原料自定义
        单位的名称（如「1 袋 = 250 g」，经实体单位覆盖折算）——与请求量走同一个
        _convert_to_base，保证两侧口径一致。

        解析不出来时退回「reference_amount 即克数」的旧口径：存量数据（100/g）
        与历史行为逐位一致，也不会因为单位被删/改名而算出离谱的缩放比。
        """
        try:
            amount = float(nutrition.reference_amount or 100.0)
        except (TypeError, ValueError):
            amount = 100.0
        if amount <= 0:
            amount = 100.0

        unit = (nutrition.reference_unit or "g").strip()
        if not unit or unit.lower() in ("g", "克"):
            return amount

        try:
            converted = self._convert_to_base(amount, unit, ingredient_id)
        except Exception:  # 单位表/覆盖行异常不该让营养查询整体失败
            return amount
        # 计数单位无单件重量时 _convert_to_base 返回 0，不在单位表里的单位会原样
        # 返回入参——两种都无法当作克当量，退回 amount。
        return converted if converted and converted > 0 else amount

    def _parse_quantity(
        self,
        quantity: str,
        quantity_range: Optional[Dict] = None
    ) -> Optional[float]:
        """
        解析数量字符串

        支持格式:
        - "100" -> 100.0
        - "100-200" -> 150.0 (取平均值)
        - {"min": 100, "max": 200} -> 150.0
        """
        try:
            if quantity_range and isinstance(quantity_range, dict):
                min_q = float(quantity_range.get("min", 0) or 0)
                max_q = float(quantity_range.get("max", 0) or 0)
                if min_q > 0 and max_q > 0:
                    return (min_q + max_q) / 2

            if quantity is not None and isinstance(quantity, str):
                # 尝试解析 "100-200" 格式
                if "-" in quantity:
                    parts = quantity.split("-")
                    if len(parts) == 2:
                        min_q = float(parts[0].strip() or 0)
                        max_q = float(parts[1].strip() or 0)
                        return (min_q + max_q) / 2

                # 尝试直接转换为 float
                return float(quantity.strip() or 0)

            if quantity is not None:
                return float(quantity or 0)

            # 如果所有值都为 None 或无效，返回默认值 0
            return 0.0

        except (ValueError, TypeError):
            # 如果解析失败，返回默认值 0
            return 0.0

    def _calculate_scaled_nutrients(
        self,
        nutrients: Dict,
        scale_factor: float
    ) -> Dict:
        """
        计算按比例缩放后的营养值
        """
        nutrients = self._ensure_structured(nutrients)

        result = {
            "core_nutrients": {},
            "all_nutrients": {},
            "nrp_totals": {}
        }

        # 处理核心营养素
        core_nutrients = nutrients.get("core_nutrients", {})
        for name, data in core_nutrients.items():
            if data is None or not isinstance(data, dict):
                continue

            value = data.get("value", 0) or 0
            nrp_pct = data.get("nrp_pct", 0) or 0

            result["core_nutrients"][name] = {
                **data,
                "value": round(float(value) * scale_factor, 2),
                "nrp_pct": round(float(nrp_pct) * scale_factor, 2)
            }

        # 处理所有营养素
        all_nutrients = nutrients.get("all_nutrients", {})
        for key, data in all_nutrients.items():
            if data is None or not isinstance(data, dict):
                continue

            value = data.get("value", 0) or 0
            nrp_pct = data.get("nrp_pct", 0) or 0

            # 尝试将英文键名转换为中文显示名称
            display_name = self.NUTRIENT_NAMES.get(key, key)

            result["all_nutrients"][display_name] = {
                **data,
                "value": round(float(value) * scale_factor, 2),
                "nrp_pct": round(float(nrp_pct) * scale_factor, 2),
                "original_key": key  # 保留原始键名用于参考
            }

        # 计算 NRV 总和
        for name, data in result["core_nutrients"].items():
            if "nrp_pct" in data:
                result["nrp_totals"][name] = data["nrp_pct"]

        return result

    # ---- 原料营养缺项 → 关联商品自定义营养加权平均 ----

    # 核心营养素显示名集合（回填值若是核心营养素，同时补进 core_nutrients）
    _CORE_NUTRIENT_NAMES = frozenset({
        "能量", "蛋白质", "脂肪", "碳水化合物", "膳食纤维",
        "钙", "铁", "钠", "钾", "维生素A", "维生素C",
        "维生素B1", "维生素B2", "维生素D", "维生素E", "维生素K", "维生素B12",
    })

    # 同义键归并：USDA 导入键与编辑器保存键不同名，按组视为同一营养素。
    # 不收录维生素A 的 RAE/IU 变体（量纲不同，不臆估）。
    _NUTRIENT_KEY_ALIASES = {
        "sugar": ("sugar", "total_sugars"),
        "trans_fat": ("trans_fat", "fatty_acids_total_trans"),
        "saturated_fat": ("saturated_fat", "saturated"),
        "monounsaturated_fat": ("monounsaturated_fat", "monounsaturated"),
        "polyunsaturated_fat": ("polyunsaturated_fat", "polyunsaturated"),
        "fiber": ("fiber", "dietary_fiber"),
        "carbohydrate": ("carbohydrate", "carbs"),
    }

    # 加权平均的基准单位：能量统一 kcal，g 家族统一 g，μg 类维生素统一 μg，
    # 其余（矿物质等）默认 mg。商品的单位换算不到基准单位时该行不参与。
    _CANONICAL_UNIT_BY_KEY = {
        "energy": "kcal",
        "protein": "g", "fat": "g", "carbohydrate": "g", "sugar": "g",
        "fiber": "g", "saturated_fat": "g", "monounsaturated_fat": "g",
        "polyunsaturated_fat": "g", "trans_fat": "g",
        "vitamin_a_rae": "μg", "vitamin_d": "μg", "vitamin_b12": "μg",
        "vitamin_k": "μg", "folate": "μg", "selenium": "μg",
    }

    # 中文显示名 → 英文键：移动端编辑器保存的营养行 all_nutrients 键是
    # 中文标签（key=中文），NUTRIENT_NAMES 反查归到英文键；同名多条时
    # 先出现者优先（如 维生素A → vitamin_a_rae）。
    _CHINESE_TO_ENGLISH_KEY: dict = {}
    for _en, _zh in NUTRIENT_NAMES.items():
        _CHINESE_TO_ENGLISH_KEY.setdefault(_zh, _en)

    @classmethod
    def _canonical_nutrient_key(cls, key: str) -> str:
        k = (key or "").strip()
        if k in cls._CHINESE_TO_ENGLISH_KEY:
            k = cls._CHINESE_TO_ENGLISH_KEY[k]
        for canonical, aliases in cls._NUTRIENT_KEY_ALIASES.items():
            if k in aliases:
                return canonical
        return k

    @staticmethod
    def _convert_nutrient_to_unit(value: float, unit: str, canonical: str):
        """把 (值, 单位) 换算到基准单位；换算不了（IU/% 等）返回 None。"""
        u = (unit or "").strip()
        if canonical == "kcal":
            if u == "kcal":
                return value
            if u in ("kJ", "kj"):
                return value / 4.184
            return None
        # 质量类：先统一到 g，再换到目标量级
        to_gram = {"g": 1.0, "mg": 0.001, "μg": 1e-6, "µg": 1e-6, "mcg": 1e-6}.get(u)
        if to_gram is None:
            return None
        from_gram = {"g": 1.0, "mg": 1e3, "μg": 1e6, "µg": 1e6}.get(canonical)
        if from_gram is None:
            return None
        return value * to_gram * from_gram

    @classmethod
    def _core_entries_for(cls, fallback: Dict[str, dict]) -> Dict[str, dict]:
        """回填营养素里属于核心集的，转成 core_nutrients 的显示名条目。"""
        entries = {}
        for key, info in fallback.items():
            display_name = cls.NUTRIENT_NAMES.get(key, key)
            if display_name in cls._CORE_NUTRIENT_NAMES:
                entries[display_name] = {**info, "key": key}
        return entries

    @staticmethod
    def _ensure_structured(nutrients: Dict) -> Dict:
        """旧版扁平格式 → 结构化格式；已是结构化（或空/非 dict）原样返回。"""
        if isinstance(nutrients, dict) and nutrients:
            has_structured = any(k in nutrients for k in ("core_nutrients", "all_nutrients", "nutrient_details"))
            if not has_structured:
                from app.services.nutrition_import_service import NutritionImportService
                core_display_map = getattr(NutritionImportService, 'CORE_DISPLAY_MAP', {})
                structured = {
                    "core_nutrients": {},
                    "all_nutrients": {},
                    "nutrient_details": {}
                }
                for name, data in nutrients.items():
                    if not isinstance(data, dict) or 'value' not in data:
                        continue
                    key = data.get('key', name)
                    info = {"value": data.get('value', 0), "unit": data.get('unit', ''), "key": key}
                    structured["all_nutrients"][key] = info
                    structured["nutrient_details"][key] = info
                    display_name = core_display_map.get(name)
                    if display_name:
                        structured["core_nutrients"][display_name] = {**info, "key": key}
                return structured
            return nutrients
        return {} if not isinstance(nutrients, dict) else nutrients

    def _products_weighted_average_nutrients(
        self, ingredient_id: int, own_keys
    ) -> Dict[str, dict]:
        """原料缺失营养素 ← 关联商品自定义营养的加权平均（每 100 g）。

        - 权重：商品价格权重 Product.price_weight（默认 50，≤0 不参与）；
        - 「有记录（含显式 0）」才参与该营养素的平均，「没有记录」不算 0；
        - 商品基准 reference_unit 为 g/克时按 reference_amount 归一到每 100 g，
          其他单位不折算（与商品营养读取「不参与缩放」的既有口径一致）；
        - 单位换算不到该营养素基准单位的商品行，该营养素跳过；
        - [own_keys] 是原料已有的**归一化键**集合（None = 原料没有任何营养行）。
        """
        import json as _json

        products = self.db.query(Product).filter(
            Product.ingredient_id == ingredient_id,
            Product.is_active == True,  # noqa: E712
        ).all()

        owned = own_keys if own_keys is not None else set()
        acc: dict = {}
        from app.services.product_nutrition_resolver import resolve_product_own_nutrition
        for product in products:
            raw, _nutrition_source = resolve_product_own_nutrition(product)
            if isinstance(raw, str):
                try:
                    raw = _json.loads(raw)
                except (TypeError, ValueError):
                    raw = None
            if not isinstance(raw, dict):
                continue
            entries = raw.get("all_nutrients")
            if not isinstance(entries, dict) or not entries:
                entries = raw.get("core_nutrients")
            if not isinstance(entries, dict) or not entries:
                continue

            try:
                weight = float(
                    product.price_weight if product.price_weight is not None else 50
                )
            except (TypeError, ValueError):
                weight = 50.0
            if weight <= 0:
                continue

            try:
                ref_amount = float(raw.get("reference_amount") or 100.0)
            except (TypeError, ValueError):
                ref_amount = 100.0
            if ref_amount <= 0:
                ref_amount = 100.0
            ref_unit = str(raw.get("reference_unit") or "g").strip().lower()
            # 基准为 g/克才归一；其他单位按「值即每 100 g」处理（不臆估换算）
            ref_grams = ref_amount if ref_unit in ("", "g", "克") else 100.0

            for key, data in entries.items():
                if not isinstance(data, dict) or "value" not in data:
                    continue
                canonical = self._canonical_nutrient_key(str(key))
                if canonical in owned:
                    continue
                try:
                    value = float(data.get("value"))
                except (TypeError, ValueError):
                    continue
                per100 = value * 100.0 / ref_grams
                converted = self._convert_nutrient_to_unit(
                    per100,
                    str(data.get("unit") or ""),
                    self._CANONICAL_UNIT_BY_KEY.get(canonical, "mg"),
                )
                if converted is None:
                    continue
                slot = acc.setdefault(canonical, [0.0, 0.0, 0])
                slot[0] += converted * weight
                slot[1] += weight
                slot[2] += 1

        result: Dict[str, dict] = {}
        for key, (weighted_sum, total_weight, used) in acc.items():
            if total_weight <= 0:
                continue
            unit = self._CANONICAL_UNIT_BY_KEY.get(key, "mg")
            value = round(weighted_sum / total_weight, 4)
            info: dict = {
                "value": value,
                "unit": unit,
                "from_products": True,
                "products_used": used,
            }
            # NRV 按每 100 g 口径计算（回填值本身就是每 100 g；0 值没有 NRV）
            display_name = self.NUTRIENT_NAMES.get(key, key)
            nrp = calc_nrv_pct(display_name, value, unit)
            if nrp is not None:
                info["nrp_pct"] = nrp
                info["standard"] = "中国GB标准"
            result[key] = info
        return result

    def _accumulate_nutrients(
        self,
        total: Dict,
        addition: Dict
    ):
        """
        累加营养数据
        """
        # 累加核心营养素
        for name, data in addition.get("core_nutrients", {}).items():
            if data is None or not isinstance(data, dict):
                continue

            if name not in total["core_nutrients"]:
                total["core_nutrients"][name] = {
                    "value": data.get("value", 0) or 0,
                    "nrp_pct": data.get("nrp_pct", 0) or 0,
                    "unit": data.get("unit", "")
                }
            else:
                total["core_nutrients"][name]["value"] += float(data.get("value", 0) or 0)
                total["core_nutrients"][name]["nrp_pct"] += float(data.get("nrp_pct", 0) or 0)

        # 累加所有营养素
        for key, data in addition.get("all_nutrients", {}).items():
            if data is None or not isinstance(data, dict):
                continue

            if key not in total["all_nutrients"]:
                total["all_nutrients"][key] = {
                    "value": data.get("value", 0) or 0,
                    "nrp_pct": data.get("nrp_pct", 0) or 0,
                    "unit": data.get("unit", "")
                }
            else:
                total["all_nutrients"][key]["value"] += float(data.get("value", 0) or 0)
                total["all_nutrients"][key]["nrp_pct"] += float(data.get("nrp_pct", 0) or 0)

    def _calculate_per_serving(
        self,
        total_nutrition: Dict,
        servings: int
    ) -> Dict:
        """
        计算每份营养
        """
        if servings <= 0:
            servings = 1

        per_serving = {
            "core_nutrients": {},
            "all_nutrients": {},
            "nrp_totals": {}
        }

        # 计算核心营养素每份值
        for name, data in total_nutrition.get("core_nutrients", {}).items():
            if data is None or not isinstance(data, dict):
                continue

            value = float(data.get("value", 0) or 0)
            nrp_pct = float(data.get("nrp_pct", 0) or 0)

            per_serving["core_nutrients"][name] = {
                **data,
                "value": round(value / servings, 2),
                "nrp_pct": round(nrp_pct / servings, 2)
            }

        # 计算所有营养素每份值
        for key, data in total_nutrition.get("all_nutrients", {}).items():
            if data is None or not isinstance(data, dict):
                continue

            value = float(data.get("value", 0) or 0)
            nrp_pct = float(data.get("nrp_pct", 0) or 0)

            per_serving["all_nutrients"][key] = {
                **data,
                "value": round(value / servings, 2),
                "nrp_pct": round(nrp_pct / servings, 2)
            }

        # 计算 NRV 每份总和
        for name, data in per_serving["core_nutrients"].items():
            if "nrp_pct" in data:
                per_serving["nrp_totals"][name] = data["nrp_pct"]

        return per_serving


async def calculate_recipe_nutrition(
    recipe_id: int,
    db: Session,
    servings: Optional[int] = None
) -> Optional[Dict]:
    """
    计算菜谱营养的便捷函数
    """
    calculator = NutritionCalculator(db)
    return calculator.calculate_recipe_nutrition(recipe_id, servings)
