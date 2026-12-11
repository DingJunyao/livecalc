"""跨地区物价对比的响应 schema。"""
from typing import Any, Dict, List, Optional

from pydantic import BaseModel


class RegionCandidate(BaseModel):
    """有价格记录的地区候选。"""

    region_id: int
    code: Optional[str] = None
    name: str
    name_en: Optional[str] = None
    display_name: str
    level: int
    path: Optional[str] = None
    record_count: int
    merchant_count: int


class RegionCandidatesResponse(BaseModel):
    regions: List[RegionCandidate]


class RegionSummaryItem(BaseModel):
    """单地区概览：记录/商品规模 + 物价指数 + 篮子日均价趋势。"""

    region_id: int
    name: str
    display_name: str
    record_count: int
    entity_count: int
    # 物价指数：基准地区=100，共同商品单价比率的中位数 ×100；无共同商品时为 None
    price_index: Optional[float] = None
    # 趋势：所有对比项都有记录的共同商品日均价（¥/斤，用户币种，
    # 前向填充到今天；与物价指数同一逐商品口径，保证与指数排序一致）
    trend: List[float] = []


class ComparisonSummaryResponse(BaseModel):
    currency: str
    base_region_id: int
    basket_size: int
    regions: List[RegionSummaryItem]


class EntityRegionPrice(BaseModel):
    """单实体×单地区：卡片价（每标准单位，与综合价同口径）+ 趋势（¥/斤）。"""

    price: Optional[float] = None
    is_stale: bool = False
    days_since_record: Optional[int] = None
    participant_count: int = 0
    unit: Optional[str] = None
    trend: List[float] = []


class EntityPriceRow(BaseModel):
    entity_id: int
    name: str
    unit: Optional[str] = None
    # 键为 region_id 字符串；该地区无数据时值为 None
    regions: Dict[str, Optional[EntityRegionPrice]]


class RegionMeta(BaseModel):
    """对比涉及的地区元数据（前端渲染列头/卡片名用）。"""

    region_id: int
    name: str
    display_name: str
    level: int


class EntityPricesResponse(BaseModel):
    currency: str
    # 趋势序列的归一单位（¥/斤，与列表迷你图同口径）
    trend_unit: str = "斤"
    regions: List[RegionMeta] = []
    entities: List[EntityPriceRow]


# ==================== 二期：菜谱 / 试算成本对比 ====================


class RecipeBreakdownItem(BaseModel):
    """菜谱成本明细行（calculate_recipe_cost_as_of 的 cost_breakdown 裁剪版）。"""

    ingredient_name: Optional[str] = None
    ingredient_id: Optional[int] = None
    quantity: Optional[float] = None
    cost: Optional[float] = None
    fallback_chain: Optional[str] = None
    aggregation_chain: Optional[str] = None
    price_recorded_at: Optional[str] = None


class RecipeRegionCost(BaseModel):
    """单菜谱×单地区：总成本/每份成本 + 明细（cost=None 的行即该地区缺价的食材）。"""

    total_cost: Optional[float] = None
    cost_per_serving: Optional[float] = None
    currency: Optional[str] = None
    missing_ingredients: List[str] = []
    breakdown: List[RecipeBreakdownItem] = []


class RecipeCostRow(BaseModel):
    recipe_id: int
    name: str
    # 键为 region_id 字符串；该地区计算失败/无数据时值为 None
    regions: Dict[str, Optional[RecipeRegionCost]]


class RecipeCostsResponse(BaseModel):
    currency: str
    regions: List[RegionMeta] = []
    recipes: List[RecipeCostRow]


class PlanRegionTotals(BaseModel):
    region_id: int
    # evaluate 的 totals：cost / calories / protein_g / carbs_g / fat_g / currency
    totals: Dict[str, Any]


class PlanEvaluateRegionsResponse(BaseModel):
    regions: List[PlanRegionTotals]


class PlanItemBody(BaseModel):
    """试算条目（与 meal_plans.PlanItemIn 同形，避免跨 API 模块耦合）。"""

    group: str = "other"
    item_type: str
    recipe_id: Optional[int] = None
    ingredient_id: Optional[int] = None
    product_id: Optional[int] = None
    servings: Optional[float] = None
    quantity: Optional[float] = None
    unit_id: Optional[int] = None
    sort_order: int = 0
    note: Optional[str] = None


class PlanEvaluateRegionsBody(BaseModel):
    kind: str = "meal"
    meal_type: str = "lunch"
    items: List[PlanItemBody] = []
    region_ids: List[int] = []
