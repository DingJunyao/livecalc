"""AI 使用策略层（通用，不限餐食推荐；设计 §4.8）。

配置来源：
- 全局：translation_configs 单行 JSON 的各场景区块（meal_plan / nutrition_scan，
  见 SCOPE_DEFAULTS）与 `ai_policy` 区块（由 usda_admin.DEFAULT_* 提供默认值，
  本模块提供读取与合并兜底）。
- 用户级：user_ai_settings（method / BYOK 凭据 / 上限覆盖）。

解析顺序：用户 method（在全局允许范围内）→ 全局 default_method → rule。
api_key 用 Fernet 加密落库（key 由 SECRET_KEY 派生），接口只回显打码值。

场景（scope）：`resolve_ai_credentials(db, user, scope)` 按 scope 取 provider / 超时，
每日上限与用量留痕也都按 scope 计数（meal_plan 的次数不占 nutrition_scan 的额度）。
"""
import base64
import datetime
import hashlib
import logging
import re
from typing import Optional

from cryptography.fernet import Fernet, InvalidToken
from sqlalchemy.orm import Session

from app.config import settings

logger = logging.getLogger("ai_policy")

SCOPE_MEAL_PLAN = "meal_plan"
SCOPE_NUTRITION_SCAN = "nutrition_scan"
AI_SCOPES = (SCOPE_MEAL_PLAN, SCOPE_NUTRITION_SCAN)

DEFAULT_MEAL_PLAN = {"provider": "claude_code", "timeout_seconds": 120}
# 拍照读营养成分表：照片会发给 AI 服务商，可单独关闭；provider 留空 = 跟随
# 餐食推荐的 provider；daily_limit 为 None = 跟随 ai_policy.daily_ai_limit。
DEFAULT_NUTRITION_SCAN = {
    "enabled": True,
    "provider": "",
    "timeout_seconds": 90,
    "daily_limit": None,
}
SCOPE_DEFAULTS = {
    SCOPE_MEAL_PLAN: DEFAULT_MEAL_PLAN,
    SCOPE_NUTRITION_SCAN: DEFAULT_NUTRITION_SCAN,
}
DEFAULT_AI_POLICY = {
    "default_method": "system_ai",
    "allow_user_choice": True,
    "allow_byok": True,
    "allow_custom_base_url": False,
    "daily_ai_limit": 20,
    "show_ai_badge": True,
}

VALID_METHODS = ("rule", "system_ai", "user_ai")
USER_AI_PROVIDERS = ("openai", "anthropic")

_fernet_cache: Optional[Fernet] = None


def _fernet() -> Fernet:
    global _fernet_cache
    if _fernet_cache is None:
        digest = hashlib.sha256(settings.jwt_secret_key.encode("utf-8")).digest()
        _fernet_cache = Fernet(base64.urlsafe_b64encode(digest))
    return _fernet_cache


def encrypt_api_key(plain: str) -> str:
    return _fernet().encrypt(plain.encode("utf-8")).decode("ascii")


def decrypt_api_key(enc: str) -> str:
    try:
        return _fernet().decrypt(enc.encode("ascii")).decode("utf-8")
    except (InvalidToken, ValueError):
        logger.warning("api_key 解密失败（密钥轮换或数据损坏），按未配置处理")
        return ""


def mask_key(plain: str) -> str:
    if not plain:
        return ""
    if len(plain) <= 8:
        return "*" * len(plain)
    return f"{plain[:4]}****{plain[-4:]}"


def _stored_config(db: Session) -> dict:
    from app.models.usda import TranslationConfig

    row = db.query(TranslationConfig).first()
    return (row.to_dict() or {}) if row else {}


def get_scope_cfg(db: Session, scope: str) -> dict:
    """某个 AI 场景的配置块（带默认合并）；未知场景返回空字典。"""
    cfg = dict(SCOPE_DEFAULTS.get(scope) or {})
    cfg.update(_stored_config(db).get(scope) or {})
    return cfg


def get_meal_plan_cfg(db: Session) -> dict:
    """meal_plan 区块（provider + timeout_seconds），带默认合并。"""
    return get_scope_cfg(db, SCOPE_MEAL_PLAN)


def get_policy(db: Session) -> dict:
    """ai_policy 区块，带默认合并。"""
    policy = dict(DEFAULT_AI_POLICY)
    policy.update(_stored_config(db).get("ai_policy") or {})
    return policy


def get_user_ai_settings(db: Session, user_id: int):
    from app.models.user_ai_settings import UserAiSettings

    return db.query(UserAiSettings).filter(
        UserAiSettings.user_id == user_id
    ).first()


def _scope_provider(db: Session, scope: str, scope_cfg: dict) -> Optional[str]:
    """场景使用的 provider：自己的 provider 优先，留空则跟随餐食推荐。"""
    provider = scope_cfg.get("provider")
    if not provider and scope != SCOPE_MEAL_PLAN:
        provider = get_scope_cfg(db, SCOPE_MEAL_PLAN).get("provider")
    return provider or None


def _rule(reason: str) -> dict:
    """不可用 AI：reason 说明原因（scope_disabled / method_rule / not_configured …），
    供没有规则可降级的场景（如拍照识别）给出提示。"""
    return {"method": "rule", "reason": reason}


def resolve_ai_credentials(
    db: Session, user, scope: str = SCOPE_MEAL_PLAN
) -> dict:
    """解析用户在某个 AI 场景下的使用方法与凭据。

    返回：
      {"method": "rule", "reason": str}
      或 {"method": "system_ai"|"user_ai", "provider": str, "scope": str,
          "section": dict, "timeout": int}
    """
    policy = get_policy(db)

    if scope not in SCOPE_DEFAULTS:
        return _rule("unknown_scope")
    scope_cfg = get_scope_cfg(db, scope)
    if scope_cfg.get("enabled") is False:
        return _rule("scope_disabled")

    row = get_user_ai_settings(db, user.id)
    user_method = (row.method if row else None) or policy["default_method"]

    # 用户自选必须被允许；否则落全局默认
    if row is not None and row.method and row.method != policy["default_method"]:
        if not policy.get("allow_user_choice"):
            user_method = policy["default_method"]

    if user_method not in ("system_ai", "user_ai"):
        return _rule("method_rule")

    timeout = int(scope_cfg.get("timeout_seconds") or 120)

    if user_method == "user_ai":
        if not policy.get("allow_byok") or row is None or not row.provider:
            return _rule("byok_unavailable")
        if row.provider not in USER_AI_PROVIDERS:
            return _rule("byok_unavailable")
        api_key = decrypt_api_key(row.api_key_enc) if row.api_key_enc else ""
        if not api_key:
            return _rule("byok_unavailable")
        base_url = row.base_url
        if base_url and not policy.get("allow_custom_base_url"):
            # 自定义端点未放开时，BYOK 只能配合管理员配置的同 provider 端点：
            # 取全局该 provider 的 base_url（若无配置则视为不可用）
            global_section = _global_ai_section(db, row.provider)
            if not global_section:
                return _rule("byok_unavailable")
            base_url = global_section.get("base_url")
        if not base_url:
            return _rule("byok_unavailable")
        return {
            "method": "user_ai",
            "provider": row.provider,
            "scope": scope,
            "section": {
                "base_url": base_url,
                "api_key": api_key,
                "model": row.model or "",
            },
            "timeout": timeout,
        }

    # system_ai：场景 provider 的全局配置
    provider = _scope_provider(db, scope, scope_cfg)
    section = _global_ai_section(db, provider)
    if not section:
        return _rule("not_configured")
    return {
        "method": "system_ai",
        "provider": provider,
        "scope": scope,
        "section": section,
        "timeout": timeout,
    }


def _global_ai_section(db: Session, provider: str) -> Optional[dict]:
    """translation_configs 里 AI provider 的配置段；claude_code/codex 无需 key。"""
    from app.models.usda import TranslationConfig
    from app.services.translate.registry import find_provider_section

    if provider in ("claude_code", "codex"):
        return {"enabled": True}
    row = db.query(TranslationConfig).first()
    stored = (row.to_dict() or {}) if row else {}
    section = find_provider_section(stored, provider)
    if not section or not section.get("enabled"):
        return None
    if not section.get("api_key") or not section.get("base_url"):
        return None
    return section


def count_today_system_ai_usage(db: Session, user_id: int, scope: str = SCOPE_MEAL_PLAN) -> int:
    """今天（UTC 日）system_ai 的 ok/fallback 次数（error 不计入消耗）。"""
    from app.models.ai_usage_event import AiUsageEvent

    start = datetime.datetime.now(datetime.timezone.utc).replace(
        hour=0, minute=0, second=0, microsecond=0
    )
    return db.query(AiUsageEvent).filter(
        AiUsageEvent.user_id == user_id,
        AiUsageEvent.scope == scope,
        AiUsageEvent.method == "system_ai",
        AiUsageEvent.status.in_(("ok", "fallback")),
        AiUsageEvent.created_at >= start,
    ).count()


def _as_int_or_none(raw) -> Optional[int]:
    """上限配置可能是表单清空后的空串或浮点：统一成 int，非法值按「未设置」处理。"""
    if raw is None or isinstance(raw, bool):
        return None
    if isinstance(raw, int):
        return raw
    if isinstance(raw, float):
        return int(raw) if raw.is_integer() else None
    text = str(raw).strip()
    return int(text) if re.fullmatch(r"-?\d+", text) else None


def scope_daily_limit(
    db: Session, scope: str, user=None, policy: Optional[dict] = None
) -> Optional[int]:
    """场景的每日 system_ai 上限：场景自己的 daily_limit 优先（None = 跟随
    ai_policy.daily_ai_limit），场景有限额时用户级覆盖再优先。返回 None 表示不设限。"""
    policy = policy or get_policy(db)
    limit = _as_int_or_none(get_scope_cfg(db, scope).get("daily_limit"))
    if limit is None:
        limit = _as_int_or_none(policy.get("daily_ai_limit"))
    if limit is None:
        # 管理员设为不限量（或未填）：用户级覆盖不生效（与改造前一致）
        return None
    if user is not None:
        row = get_user_ai_settings(db, user.id)
        if row is not None and row.daily_ai_limit_override is not None:
            limit = int(row.daily_ai_limit_override)
    if limit < 0:
        return None
    return limit


def system_ai_limit_reached(
    db: Session, user, policy: Optional[dict] = None, scope: str = SCOPE_MEAL_PLAN
) -> bool:
    limit = scope_daily_limit(db, scope, user=user, policy=policy)
    if limit is None:
        return False
    return count_today_system_ai_usage(db, user.id, scope) >= limit


def record_usage(
    db: Session, user_id: int, scope: str, method: str,
    provider: Optional[str], status: str,
) -> None:
    """记一条用量事件并提交；失败只留日志，不影响主流程。"""
    from app.models.ai_usage_event import AiUsageEvent

    try:
        db.add(AiUsageEvent(
            user_id=user_id, scope=scope, method=method,
            provider=provider, status=status,
        ))
        db.commit()
    except Exception:
        db.rollback()
        logger.warning("记录 AI 用量事件失败", exc_info=True)
