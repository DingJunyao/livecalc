"""拍照读营养成分表端点：可用性、策略闸门、图片校验、识别与用量留痕。"""
import datetime

import pytest
from fastapi.testclient import TestClient

from conftest import FakeUser, NonAdminFakeUser, TestingSessionLocal, engine
from app.core.database import Base
from app.main import app
from app.models.ai_usage_event import AiUsageEvent
from app.models.user_ai_settings import UserAiSettings
from app.models.usda import TranslationConfig
from app.services import ai_policy
from app.services.nutrition_label_scan import SCOPE

BASE = "/api/v1/nutrition/scan-label"
JPEG = b"\xff\xd8\xff\xe0" + b"\x00" * 32
client = TestClient(app)

OPENAI_SECTION = {
    "enabled": True, "base_url": "https://api.example.com/v1",
    "api_key": "sk-test", "model": "gpt-x",
}


@pytest.fixture(scope="module", autouse=True)
def _restore_translation_config():
    """本模块整份改写 translation_configs；结束时还原，不影响其它模块留下的配置。"""
    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    try:
        row = db.query(TranslationConfig).first()
        snapshot = None if row is None else row.to_dict()
    finally:
        db.close()
    yield
    db = TestingSessionLocal()
    try:
        row = db.query(TranslationConfig).first()
        if row is not None:
            row.config = snapshot or {}
            db.commit()
    finally:
        db.close()


def _configure(**blocks):
    """整份替换 translation_configs（不与上一个用例的区块合并），并清掉假用户的
    AI 设置与用量事件。"""
    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    try:
        db.query(UserAiSettings).delete()
        db.query(AiUsageEvent).delete()
        row = db.query(TranslationConfig).first()
        if row is None:
            row = TranslationConfig(config={})
            db.add(row)
        row.config = dict(blocks)
        db.commit()
    finally:
        db.close()


def _usage(statuses=None):
    db = TestingSessionLocal()
    try:
        query = db.query(AiUsageEvent).filter(AiUsageEvent.user_id == FakeUser.id)
        if statuses:
            query = query.filter(AiUsageEvent.status.in_(statuses))
        return [(e.scope, e.method, e.provider, e.status) for e in query.all()]
    finally:
        db.close()


def _fake_runner(responses):
    """按调用顺序吐出给定文本的假图片通道；记录每次调用。"""
    calls = []

    def build(creds):
        async def runner(prompt, system_prompt, images):
            calls.append({
                "prompt": prompt,
                "system": system_prompt,
                "media_types": [image.media_type for image in images],
                "sizes": [len(image.data) for image in images],
            })
            out = responses[len(calls) - 1]
            if isinstance(out, Exception):
                raise out
            return out
        return runner
    return build, calls


VALID = (
    '```json\n{"product_name": " test ", "basis": {"amount": 100, "unit": "g"}, '
    '"nutrients": [{"name": "能量", "value": 1822, "unit": "kJ"}, '
    '{"name": "钠", "value": 20, "unit": "mg"}], "unreadable": []}\n```'
)


# ==================== 可用性 ====================

def test_status_default_available(as_admin):
    _configure()
    resp = client.get(BASE)
    assert resp.status_code == 200, resp.text
    data = resp.json()
    # 默认 provider 跟随 meal_plan（claude_code 无需密钥）
    assert data["available"] is True and data["reason"] is None
    assert data["method"] == "system_ai" and data["provider"] == "claude_code"
    assert data["remaining"] == 20
    # 凭据（含密钥）不能回给客户端
    assert "creds" not in data and "section" not in data


def test_status_reasons(as_admin):
    # 管理员关闭该功能
    _configure(nutrition_scan={"enabled": False})
    data = client.get(BASE).json()
    assert data["available"] is False and data["reason"] == "scope_disabled"

    # 用户自己选了「规则组合」
    _configure()
    db = TestingSessionLocal()
    db.add(UserAiSettings(user_id=FakeUser.id, method="rule"))
    db.commit()
    db.close()
    data = client.get(BASE).json()
    assert data["available"] is False and data["reason"] == "method_rule"

    # meal_plan 选了 openai 但 openai 未启用
    _configure(meal_plan={"provider": "openai", "timeout_seconds": 120})
    data = client.get(BASE).json()
    assert data["available"] is False and data["reason"] == "not_configured"

    # 该场景单独指定 provider（不跟随 meal_plan）
    _configure(
        meal_plan={"provider": "openai"},
        nutrition_scan={"provider": "anthropic"},
        ai={"providers": {
            "openai": OPENAI_SECTION,
            "anthropic": {**OPENAI_SECTION, "base_url": "https://api.anthropic.com"},
        }},
    )
    data = client.get(BASE).json()
    assert data["available"] is True and data["provider"] == "anthropic"


def test_status_limit_is_per_scope(as_admin):
    def _add_usage(scope):
        db = TestingSessionLocal()
        db.add(AiUsageEvent(
            user_id=FakeUser.id, scope=scope, method="system_ai",
            provider="claude_code", status="ok",
            created_at=datetime.datetime.now(datetime.timezone.utc)))
        db.commit()
        db.close()

    _configure(ai_policy={"daily_ai_limit": 1})
    # 餐食推荐的用量不占拍照识别的额度
    _add_usage("meal_plan")
    data = client.get(BASE).json()
    assert data["available"] is True and data["remaining"] == 1

    _add_usage(SCOPE)
    data = client.get(BASE).json()
    assert data["available"] is False
    assert data["reason"] == "limit_reached" and data["remaining"] == 0

    # 场景自己的 daily_limit 优先于全局上限
    _configure(ai_policy={"daily_ai_limit": 1}, nutrition_scan={"daily_limit": 5})
    _add_usage(SCOPE)
    data = client.get(BASE).json()
    assert data["available"] is True and data["remaining"] == 4


# ==================== 识别 ====================

def test_scan_success_records_ok_usage(as_admin, monkeypatch):
    _configure()
    build, calls = _fake_runner([VALID])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)

    resp = client.post(BASE, files={"file": ("label.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 200, resp.text
    data = resp.json()
    assert data["basis"] == {"amount": 100.0, "unit": "g"}
    assert data["product_name"] == "test"
    assert [n["key"] for n in data["nutrients"]] == ["energy", "sodium"]
    assert data["nutrients"][0] == {
        "key": "energy", "name": "能量", "value": 1822.0, "unit": "kJ", "raw_name": "能量"}
    assert data["warnings"] == []
    assert data["method"] == "system_ai" and data["provider"] == "claude_code"

    assert len(calls) == 1
    # 图片原样送进模型通道，提示词带识别指令
    assert calls[0]["media_types"] == ["image/jpeg"] and calls[0]["sizes"] == [len(JPEG)]
    assert "营养成分表" in calls[0]["system"]
    assert _usage() == [(SCOPE, "system_ai", "claude_code", "ok")]


def test_scan_retries_once_on_garbage(as_admin, monkeypatch):
    _configure()
    build, calls = _fake_runner(["我看不清", VALID])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)

    resp = client.post(BASE, files={"file": ("label.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 200, resp.text
    assert len(calls) == 2
    assert "重新" in calls[1]["prompt"]
    assert _usage() == [(SCOPE, "system_ai", "claude_code", "ok")]


def test_scan_no_label_and_unreadable_consume_quota(as_admin, monkeypatch):
    _configure()
    build, _ = _fake_runner(['{"error": "no_label"}'])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)
    resp = client.post(BASE, files={"file": ("label.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 422, resp.text
    assert "没有找到营养成分表" in resp.json()["detail"]
    assert _usage() == [(SCOPE, "system_ai", "claude_code", "fallback")]

    build, _ = _fake_runner(["x", "y"])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)
    resp = client.post(BASE, files={"file": ("label.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 502, resp.text
    assert _usage(statuses=("fallback",)) == [
        (SCOPE, "system_ai", "claude_code", "fallback"),
        (SCOPE, "system_ai", "claude_code", "fallback"),
    ]


def test_scan_runner_failure_is_error_not_quota(as_admin, monkeypatch):
    _configure()
    build, calls = _fake_runner([RuntimeError("upstream down")])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)
    resp = client.post(BASE, files={"file": ("label.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 502, resp.text
    # 调用异常不重试（网络/上游问题重试大概率同样失败），且不占额度
    assert len(calls) == 1
    assert _usage() == [(SCOPE, "system_ai", "claude_code", "error")]


def test_scan_byok_records_user_ai(as_admin, monkeypatch):
    _configure(ai={"providers": {"openai": OPENAI_SECTION}})
    db = TestingSessionLocal()
    db.add(UserAiSettings(
        user_id=FakeUser.id, method="user_ai", provider="openai",
        base_url="https://api.example.com/v1", model="gpt-x",
        api_key_enc=ai_policy.encrypt_api_key("sk-user"),
    ))
    db.commit()
    db.close()
    build, _ = _fake_runner([VALID])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)

    data = client.get(BASE).json()
    assert data["available"] is True and data["method"] == "user_ai"
    assert data["provider"] == "openai" and data["remaining"] is None  # BYOK 不设限

    resp = client.post(BASE, files={"file": ("label.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 200, resp.text
    assert resp.json()["method"] == "user_ai"
    assert _usage() == [(SCOPE, "user_ai", "openai", "ok")]


# ==================== 闸门与校验 ====================

def test_scan_blocked_reasons(as_admin, monkeypatch):
    build, calls = _fake_runner([VALID])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)

    _configure(nutrition_scan={"enabled": False})
    assert client.post(BASE, files={"file": ("a.jpg", JPEG)}).status_code == 403

    _configure()
    db = TestingSessionLocal()
    db.add(UserAiSettings(user_id=FakeUser.id, method="rule"))
    db.commit()
    db.close()
    assert client.post(BASE, files={"file": ("a.jpg", JPEG)}).status_code == 400

    _configure(meal_plan={"provider": "openai"})
    assert client.post(BASE, files={"file": ("a.jpg", JPEG)}).status_code == 503

    _configure(ai_policy={"daily_ai_limit": 0})
    assert client.post(BASE, files={"file": ("a.jpg", JPEG)}).status_code == 429

    # 闸门挡下的请求不会打到模型
    assert calls == [] and _usage() == []


def test_scan_rejects_bad_images_without_calling_model(as_admin, monkeypatch):
    _configure()
    build, calls = _fake_runner([VALID])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)

    # 不是图片（content_type 说是 jpeg 也不认）
    resp = client.post(BASE, files={"file": ("a.jpg", b"hello world", "image/jpeg")})
    assert resp.status_code == 400, resp.text

    # 超过大小上限
    monkeypatch.setattr("app.api.nutrition_scan.MAX_IMAGE_BYTES", 16)
    resp = client.post(BASE, files={"file": ("a.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 413, resp.text

    assert calls == [] and _usage() == []


def test_scan_requires_login():
    resp = client.get(BASE)
    assert resp.status_code == 401


def test_scan_works_for_non_admin(as_non_admin, monkeypatch):
    _configure()
    build, _ = _fake_runner([VALID])
    monkeypatch.setattr("app.api.nutrition_scan._build_vision_runner", build)
    resp = client.post(BASE, files={"file": ("label.jpg", JPEG, "image/jpeg")})
    assert resp.status_code == 200, resp.text
    assert NonAdminFakeUser.id != FakeUser.id
