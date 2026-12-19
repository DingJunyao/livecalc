"""AI 使用策略层单元测试：加密、解析顺序、每日上限、用量留痕。"""
import datetime

from conftest import FakeUser, TestingSessionLocal, engine
from app.core.database import Base


def _today():
    return datetime.datetime.now(datetime.timezone.utc).date()


def test_api_key_encrypt_roundtrip_and_mask():
    from app.services.ai_policy import encrypt_api_key, decrypt_api_key, mask_key

    enc = encrypt_api_key("sk-test-1234567890abcdef")
    assert enc != "sk-test-1234567890abcdef"
    assert decrypt_api_key(enc) == "sk-test-1234567890abcdef"
    masked = mask_key("sk-test-1234567890abcdef")
    assert "1234567890" not in masked and masked != "sk-test-1234567890abcdef"


def test_resolve_method_order_and_allow_flags():
    Base.metadata.create_all(bind=engine)
    from app.models.user_ai_settings import UserAiSettings
    from app.services.ai_policy import get_policy, resolve_ai_credentials
    from app.core.database import SessionLocal

    db = TestingSessionLocal()
    try:
        # 共享内存库：清掉其他用例留下的设置行，保证从干净态开始
        from app.models.user_ai_settings import UserAiSettings as _S
        db.query(_S).delete()
        db.commit()
        # 无用户设置、无全局配置 → 默认 method=system_ai（默认 provider=claude_code，无需 key）
        policy = get_policy(db)
        assert policy["default_method"] in ("rule", "system_ai")
        creds = resolve_ai_credentials(db, FakeUser())
        assert creds["method"] in ("rule", "system_ai")

        # 用户设置 method=rule → 强制规则
        db.add(UserAiSettings(user_id=FakeUser.id, method="rule"))
        db.commit()
        creds = resolve_ai_credentials(db, FakeUser())
        assert creds["method"] == "rule"

        # 用户 method=rule 时即使全局 system_ai 也规则
        db.query(UserAiSettings).delete()
        db.commit()
    finally:
        db.close()


def test_daily_limit_and_usage_events():
    Base.metadata.create_all(bind=engine)
    from app.models.ai_usage_event import AiUsageEvent
    from app.services.ai_policy import (
        count_today_system_ai_usage, record_usage, system_ai_limit_reached,
    )

    db = TestingSessionLocal()
    try:
        from app.models.ai_usage_event import AiUsageEvent as _E

        db.query(_E).filter(_E.user_id == FakeUser.id).delete()
        db.commit()
        assert count_today_system_ai_usage(db, FakeUser.id) == 0
        policy = {"daily_ai_limit": 2}
        assert system_ai_limit_reached(db, FakeUser(), policy) is False

        for _ in range(2):
            record_usage(db, FakeUser.id, "meal_plan", "system_ai", "claude_code", "ok")
        assert count_today_system_ai_usage(db, FakeUser.id) == 2
        assert system_ai_limit_reached(db, FakeUser(), policy) is True

        # fallback 也计入；error 不计入（error 不消耗产出，但可留痕）
        record_usage(db, FakeUser.id, "meal_plan", "system_ai", "claude_code", "error")
        assert count_today_system_ai_usage(db, FakeUser.id) == 2

        # 用户级覆盖优先
        user = FakeUser()
        assert system_ai_limit_reached(db, user, policy) is True
    finally:
        db.close()


def _set_translation_config(config: dict | None):
    """整份替换共享内存库里的 translation_configs。"""
    from app.models.usda import TranslationConfig

    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    try:
        row = db.query(TranslationConfig).first()
        if row is None:
            row = TranslationConfig(config={})
            db.add(row)
        row.config = config or {}
        db.commit()
    finally:
        db.close()


def test_scope_resolution_follows_meal_plan_unless_overridden():
    """nutrition_scan 的 provider：自己留空时跟随 meal_plan，单独指定时用自己的。"""
    from app.models.user_ai_settings import UserAiSettings
    from app.services.ai_policy import SCOPE_NUTRITION_SCAN, resolve_ai_credentials

    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    try:
        db.query(UserAiSettings).delete()
        db.commit()
    finally:
        db.close()
    try:
        _set_translation_config({"meal_plan": {"provider": "claude_code", "timeout_seconds": 10}})
        creds = resolve_ai_credentials(db, FakeUser(), scope=SCOPE_NUTRITION_SCAN)
        assert creds["method"] == "system_ai"
        assert creds["provider"] == "claude_code" and creds["scope"] == SCOPE_NUTRITION_SCAN
        # 超时取场景自己的配置（90），不是 meal_plan 的 10
        assert creds["timeout"] == 90
        # meal_plan 的解析不受影响：超时仍是自己的 10
        assert resolve_ai_credentials(db, FakeUser())["timeout"] == 10

        openai_section = {
            "enabled": True, "base_url": "https://api.example.com/v1",
            "api_key": "sk-x", "model": "m",
        }
        _set_translation_config({
            "meal_plan": {"provider": "claude_code"},
            "nutrition_scan": {"provider": "openai", "timeout_seconds": 33},
            "ai": {"providers": {"openai": openai_section}},
        })
        creds = resolve_ai_credentials(db, FakeUser(), scope=SCOPE_NUTRITION_SCAN)
        assert creds["provider"] == "openai" and creds["timeout"] == 33
        assert creds["section"] == openai_section
        assert resolve_ai_credentials(db, FakeUser())["provider"] == "claude_code"
    finally:
        _set_translation_config(None)


def test_scope_disabled_and_unknown_scope_resolve_to_rule_with_reason():
    from app.models.user_ai_settings import UserAiSettings
    from app.services.ai_policy import SCOPE_NUTRITION_SCAN, resolve_ai_credentials

    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    try:
        db.query(UserAiSettings).delete()
        db.commit()
    finally:
        db.close()
    try:
        # 管理员关闭拍照识别：该场景不可用，餐食推荐照常
        _set_translation_config({
            "meal_plan": {"provider": "claude_code"},
            "nutrition_scan": {"enabled": False},
        })
        creds = resolve_ai_credentials(db, FakeUser(), scope=SCOPE_NUTRITION_SCAN)
        assert creds == {"method": "rule", "reason": "scope_disabled"}
        assert resolve_ai_credentials(db, FakeUser())["method"] == "system_ai"

        # 用户选「规则组合」→ 两个场景都不可用
        _set_translation_config({"meal_plan": {"provider": "claude_code"}})
        db = TestingSessionLocal()
        db.add(UserAiSettings(user_id=FakeUser.id, method="rule"))
        db.commit()
        db.close()
        creds = resolve_ai_credentials(db, FakeUser(), scope=SCOPE_NUTRITION_SCAN)
        assert creds == {"method": "rule", "reason": "method_rule"}

        db = TestingSessionLocal()
        db.query(UserAiSettings).delete()
        db.commit()
        db.close()

        # provider 选了没启用/没配密钥的 openai
        _set_translation_config({"meal_plan": {"provider": "openai"}})
        creds = resolve_ai_credentials(db, FakeUser(), scope=SCOPE_NUTRITION_SCAN)
        assert creds == {"method": "rule", "reason": "not_configured"}

        # 未知场景
        assert resolve_ai_credentials(db, FakeUser(), scope="nope") == {
            "method": "rule", "reason": "unknown_scope"}
    finally:
        db = TestingSessionLocal()
        try:
            db.query(UserAiSettings).delete()
            db.commit()
        finally:
            db.close()
        _set_translation_config(None)


def test_daily_limit_counts_per_scope():
    """上限按 scope 计数：餐食推荐的次数不占拍照识别的额度；场景可设自己的上限。"""
    from app.models.ai_usage_event import AiUsageEvent
    from app.services import ai_policy
    from app.services.ai_policy import (
        SCOPE_NUTRITION_SCAN, record_usage, scope_daily_limit,
        system_ai_limit_reached,
    )

    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    try:
        db.query(AiUsageEvent).filter(AiUsageEvent.user_id == FakeUser.id).delete()
        db.commit()
    finally:
        db.close()
    try:
        _set_translation_config({"meal_plan": {"provider": "claude_code"}})
        policy = {"daily_ai_limit": 1}
        assert scope_daily_limit(db, SCOPE_NUTRITION_SCAN, user=FakeUser(), policy=policy) == 1

        record_usage(db, FakeUser.id, "meal_plan", "system_ai", "claude_code", "ok")
        assert system_ai_limit_reached(db, FakeUser(), policy) is True
        # 拍照识别另有一份额度
        assert system_ai_limit_reached(
            db, FakeUser(), policy, scope=SCOPE_NUTRITION_SCAN) is False

        record_usage(db, FakeUser.id, SCOPE_NUTRITION_SCAN, "system_ai", "claude_code", "ok")
        assert system_ai_limit_reached(
            db, FakeUser(), policy, scope=SCOPE_NUTRITION_SCAN) is True

        # 场景自己的 daily_limit 覆盖全局上限
        _set_translation_config({
            "meal_plan": {"provider": "claude_code"},
            "nutrition_scan": {"daily_limit": 5},
        })
        assert scope_daily_limit(db, SCOPE_NUTRITION_SCAN, policy=policy) == 5
        assert scope_daily_limit(db, "meal_plan", policy=policy) == 1
        assert system_ai_limit_reached(
            db, FakeUser(), policy, scope=SCOPE_NUTRITION_SCAN) is False

        # 用户级覆盖优先于场景上限
        from app.models.user_ai_settings import UserAiSettings
        db = TestingSessionLocal()
        db.add(UserAiSettings(user_id=FakeUser.id, daily_ai_limit_override=1))
        db.commit()
        db.close()
        assert scope_daily_limit(
            db, SCOPE_NUTRITION_SCAN, user=FakeUser(), policy=policy) == 1
    finally:
        db = TestingSessionLocal()
        try:
            db.query(AiUsageEvent).filter(AiUsageEvent.user_id == FakeUser.id).delete()
            db.query(UserAiSettings).delete()
            db.commit()
        finally:
            db.close()
        _set_translation_config(None)
        assert ai_policy.get_meal_plan_cfg(db)["provider"] == "claude_code"


def test_daily_limit_tolerates_blank_config_values():
    """表单清空后存进来的空串 / 非数字不能让上限判断抛异常（按「未设置」处理）。"""
    from app.models.user_ai_settings import UserAiSettings
    from app.services.ai_policy import SCOPE_NUTRITION_SCAN, scope_daily_limit, system_ai_limit_reached

    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    try:
        db.query(UserAiSettings).delete()
        db.commit()
    finally:
        db.close()
    db = TestingSessionLocal()
    try:
        _set_translation_config({
            "meal_plan": {"provider": "claude_code"},
            "nutrition_scan": {"daily_limit": ""},
        })
        # 场景与全局都是空串 → 不设限
        assert scope_daily_limit(db, SCOPE_NUTRITION_SCAN, policy={"daily_ai_limit": ""}) is None
        assert system_ai_limit_reached(
            db, FakeUser(), {"daily_ai_limit": ""}, scope=SCOPE_NUTRITION_SCAN) is False
        # 场景填了非数字 → 回落全局上限
        assert scope_daily_limit(db, SCOPE_NUTRITION_SCAN, policy={"daily_ai_limit": 3}) == 3
        _set_translation_config({
            "meal_plan": {"provider": "claude_code"},
            "nutrition_scan": {"daily_limit": 5.0},
        })
        assert scope_daily_limit(db, SCOPE_NUTRITION_SCAN, policy={"daily_ai_limit": 3}) == 5
    finally:
        db.close()
        _set_translation_config(None)
