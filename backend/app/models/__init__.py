from app.models.user import User
from app.models.user_place import UserPlace
from app.models.merchant import Merchant
from app.models.product import ProductRecord, RecordType
from app.models.nutrition_data import NutritionData  # 从 nutrition_data 导入，避免重复定义
from app.models.nutrition import Ingredient, IngredientNutritionMapping  # nutrition.py 中的其他模型
from app.models.recipe import Recipe, RecipeIngredient
from app.models.expense import Expense, ExpenseType
from app.models.invite_code import InviteCode
from app.models.system_config import SystemConfig
from app.models.ingredient_category import IngredientCategory
from app.models.unit import Unit, UnitConversion
from app.models.region_unit_setting import RegionUnitSetting, UserUnitPreference
from app.models.ingredient_density import IngredientDensity
from app.models.ingredient_hierarchy import IngredientHierarchy
from app.models.product_ingredient_link import ProductIngredientLink
from app.models.user_product_weight_override import UserProductWeightOverride
from app.models.product_entity import Product
from app.models.product_barcode import ProductBarcode
from app.models.product_spec_group import ProductSpecGroup
from app.models.user_ingredient_preference import UserIngredientPreference
from app.models.user_favorite import UserFavorite
from app.models.meal_plan import MealPlan, MealPlanItem
from app.models.administrative_region import AdministrativeRegion
from app.models.map_config import MapConfiguration
from app.models.entity_unit_override import EntityUnitOverride
from app.models.entity_density import EntityDensity
from app.models.entity_quantity_link import EntityQuantityLink
from app.models.usda import UsdaFood, UsdaFoodNutrient, TranslationConfig, UsdaTask
from app.models.agent_session import AgentSession
from app.models.agent_message import AgentMessage
from app.models.agent_approval import AgentApproval
from app.models.user_merchant_product_order import UserMerchantProductOrder
from app.models.daily_recommendation import DailyRecommendation
from app.models.daily_recommendation_item import DailyRecommendationItem
from app.models.user_ai_settings import UserAiSettings
from app.models.ai_usage_event import AiUsageEvent
from app.models.user_ingredient_blacklist import UserIngredientBlacklist
from app.models.blacklist_group_subscription import BlacklistGroupSubscription
from app.models.blacklist_group import BlacklistGroup, BlacklistGroupIngredient
from app.models.user_oauth_account import UserOauthAccount
from app.models.storage_configuration import StorageConfiguration
from app.models.image_tracking import ImageTracking
from app.models.barcode_lookup_cache import BarcodeLookupCache
from app.models.currency import Currency
from app.models.exchange_rate_snapshot import ExchangeRateSnapshot
from app.models.user_calc_scope import UserCalcScope
# 账号注销/审计相关：保证 Base.metadata 里包含这些表（新建空库 create_all 时才不会缺表）
from app.models.operation_log import OperationLog
from app.models.import_task import ImportTask
from app.models.change_proposal import ChangeProposal
from app.models.ingredient_merge_record import IngredientMergeRecord

__all__ = [
    "User", "UserPlace", "Merchant", "ProductRecord", "RecordType",
    "NutritionData", "Ingredient", "IngredientNutritionMapping",
    "Recipe", "RecipeIngredient",
    "Expense", "ExpenseType", "InviteCode",
    "IngredientCategory",
    "Unit", "UnitConversion",
    "RegionUnitSetting", "UserUnitPreference",
    "IngredientDensity",
    "IngredientHierarchy",
    "ProductIngredientLink",
    "UserProductWeightOverride",
    "Product",
    "ProductBarcode",
    "ProductSpecGroup",
    "UserIngredientPreference",
    "UserFavorite",
    "MealPlan",
    "MealPlanItem",
    "AdministrativeRegion",
    "MapConfiguration",
    "EntityUnitOverride",
    "EntityDensity",
    "EntityQuantityLink",
    "UsdaFood", "UsdaFoodNutrient", "TranslationConfig", "UsdaTask",
    "AgentSession", "AgentMessage", "AgentApproval",
    "UserMerchantProductOrder",
    "SystemConfig",
    "DailyRecommendation",
    "DailyRecommendationItem",
    "UserAiSettings",
    "AiUsageEvent",
    "UserIngredientBlacklist",
    "BlacklistGroup",
    "BlacklistGroupIngredient",
    "BlacklistGroupSubscription",
    "UserOauthAccount",
    "StorageConfiguration",
    "ImageTracking",
    "BarcodeLookupCache",
    "Currency", "ExchangeRateSnapshot",
    "UserCalcScope",
]
