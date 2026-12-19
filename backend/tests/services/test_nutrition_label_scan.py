"""拍照读营养成分表：模型输出归一化 + provider 图片通道的请求形状。"""
import asyncio
import base64
import json

import pytest

from app.services.nutrition_label_scan import (
    extract_json,
    normalize_basis,
    normalize_scan,
    canonical_nutrient,
    canonical_unit,
)
from app.services.translate.base import ImagePart


# ==================== 归一化 ====================

def test_extract_json_tolerates_fences_and_noise():
    raw = {"basis": {"amount": 100, "unit": "g"}, "nutrients": []}
    assert extract_json(raw) == raw
    assert extract_json("```json\n{\"a\": 1}\n```") == {"a": 1}
    # 前后有多余文字、字符串里带花括号
    assert extract_json('结果如下：{"a": "x}y", "b": {"c": 1}} 完') == {"a": "x}y", "b": {"c": 1}}
    assert extract_json("not json") is None
    assert extract_json(None) is None
    assert extract_json("[1, 2]") is None


def test_normalize_scan_full_label():
    raw = {
        "product_name": "XX牌 味精",
        "basis": {"amount": 100, "unit": "g"},
        "nutrients": [
            {"name": "能量", "value": 1822, "unit": "kJ"},
            {"name": "蛋白质", "value": "8.0g", "unit": ""},       # 单位并进 value
            {"name": "饱和脂肪（酸）", "value": "≤0.3", "unit": "g"},  # 限定符
            {"name": "钠", "value": "1,200", "unit": "mg"},        # 千分位
            {"name": "牛磺酸", "value": 50, "unit": "mg"},         # 定义表外 → 自定义行
            {"name": "维生素A（视黄醇当量）", "value": 120, "unit": "μg"},
        ],
        "unreadable": [],
    }
    result = normalize_scan(raw)
    by_key = {n["key"] or n["raw_name"]: n for n in result["nutrients"]}
    assert by_key["energy"] == {"key": "energy", "name": "能量", "value": 1822.0, "unit": "kJ", "raw_name": "能量"}
    assert by_key["protein"]["value"] == 8.0 and by_key["protein"]["unit"] == "g"
    assert by_key["saturated_fat"]["key"] == "saturated_fat"
    assert by_key["saturated_fat"]["name"] == "饱和脂肪"
    assert by_key["sodium"]["value"] == 1200.0
    assert by_key["牛磺酸"] == {"key": None, "name": "牛磺酸", "value": 50.0, "unit": "mg", "raw_name": "牛磺酸"}
    assert by_key["vitamin_a_rae"]["unit"] == "μg"
    assert result["basis"] == {"amount": 100.0, "unit": "g"}
    assert result["product_name"] == "XX牌 味精"
    # 限定符只提示、不拦（warnings 是 code + 参数，由前端翻译）
    assert result["warnings"] == [
        {"code": "bound", "name": "饱和脂肪（酸）", "bound": "≤", "value": 0.3}]


def test_normalize_scan_drops_unreadable_and_duplicates_with_warnings():
    raw = {
        "nutrients": [
            {"name": "能量", "value": 1822, "unit": "kJ"},
            {"name": "铁", "value": None, "unit": "mg"},
            {"name": "钙", "value": 80, "unit": "XX"},
            {"name": "能量", "value": 435, "unit": "kcal"},
            {"name": "维生素C", "value": -1, "unit": "mg"},
        ],
        "unreadable": ["锌", {"name": "硒"}],
    }
    result = normalize_scan(raw)
    assert [n["key"] for n in result["nutrients"]] == ["energy"]
    assert result["warnings"] == [
        {"code": "value_unreadable", "name": "铁"},
        {"code": "unit_unknown", "name": "钙", "unit": "XX"},
        {"code": "duplicate", "name": "能量"},
        {"code": "value_unreadable", "name": "维生素C"},
        {"code": "unreadable", "name": "锌"},
        {"code": "unreadable", "name": "硒"},
        {"code": "basis_fallback"},
    ]


def test_normalize_scan_english_label_and_rare_units():
    raw = {
        "basis": {"amount": 240, "unit": "mL"},
        "nutrients": [
            {"name": "Calories", "value": 110, "unit": "kcal"},
            {"name": "Total Fat", "value": 2.5, "unit": "g"},
            {"name": "Saturated Fat", "value": 1, "unit": "g"},
            {"name": "Sodium", "value": 95, "unit": "mg"},
            {"name": "Total Sugars", "value": 12, "unit": "g"},
            {"name": "Niacin", "value": 2000, "unit": "焦耳"},  # 焦耳 → kJ
            {"name": "铁", "value": 2, "unit": "mcg"},
        ],
    }
    result = normalize_scan(raw)
    keys = [n["key"] for n in result["nutrients"]]
    assert keys == ["energy", "fat", "saturated_fat", "sodium", "sugar", "niacin", "iron"]
    niacin = result["nutrients"][5]
    assert niacin["value"] == pytest.approx(2.0) and niacin["unit"] == "kJ"
    assert result["nutrients"][6]["unit"] == "μg"
    assert result["basis"] == {"amount": 240.0, "unit": "mL"}


def test_normalize_scan_caps_items():
    raw = {"nutrients": [
        {"name": f"自定义{i}", "value": 1, "unit": "g"} for i in range(60)
    ]}
    assert len(normalize_scan(raw)["nutrients"]) == 40


@pytest.mark.parametrize("name,expected", [
    ("能量", ("energy", "能量")), ("Energy", ("energy", "能量")), ("热量", ("energy", "能量")),
    ("饱和脂肪（酸）", ("saturated_fat", "饱和脂肪")),
    ("饱和脂肪酸", ("saturated_fat", "饱和脂肪")),
    ("Saturated fat", ("saturated_fat", "饱和脂肪")),
    ("反式脂肪（酸）", ("trans_fat", "反式脂肪")),
    ("碳水化合物", ("carbohydrate", "碳水化合物")),
    ("Total Carbohydrate", ("carbohydrate", "碳水化合物")),
    ("维生素A（视黄醇当量）", ("vitamin_a_rae", "维生素A")),
    ("叶酸（DFE）", ("folate", "叶酸")),
    ("烟酸", ("niacin", "烟酸")),
    ("膳食纤维", ("fiber", "膳食纤维")),
    ("牛磺酸", (None, None)), ("", (None, None)),
])
def test_canonical_nutrient(name, expected):
    assert canonical_nutrient(name) == expected


@pytest.mark.parametrize("raw,expected", [
    ("kJ", "kJ"), ("kj", "kJ"), ("千焦", "kJ"), ("kcal", "kcal"), ("大卡", "kcal"),
    ("g", "g"), ("克", "g"), ("mg", "mg"), ("毫克", "mg"), ("μg", "μg"), ("µg", "μg"),
    ("ug", "μg"), ("mcg", "μg"), ("IU", "IU"), ("ml", "mL"), ("L", "L"), ("J", "J"),
    ("XX", None), (None, None), ("", None),
])
def test_canonical_unit(raw, expected):
    assert canonical_unit(raw) == expected


def test_normalize_basis_variants():
    assert normalize_basis({"amount": 100, "unit": "g"}) == ({"amount": 100.0, "unit": "g"}, False)
    assert normalize_basis({"amount": "100g", "unit": ""}) == ({"amount": 100.0, "unit": "g"}, False)
    assert normalize_basis("每份（30g）") == ({"amount": 30.0, "unit": "g"}, False)
    assert normalize_basis("每100mL") == ({"amount": 100.0, "unit": "mL"}, False)
    # 非质量/体积单位、非正数、缺省 → 回落每 100 g 并提示
    fallback = ({"amount": 100.0, "unit": "g"}, True)
    assert normalize_basis({"amount": 1, "unit": "袋"}) == fallback
    assert normalize_basis({"amount": 0, "unit": "g"}) == fallback
    assert normalize_basis(None) == fallback


# ==================== provider 图片通道 ====================

IMAGE = ImagePart(media_type="image/jpeg", data=b"\xff\xd8\xfffake")


def _run(coro):
    return asyncio.run(coro)


def test_openai_compat_image_payload(monkeypatch):
    from app.services.translate.openai_compat import OpenAICompatTranslator

    captured = {}

    async def fake_post(self, payload):
        captured.update(payload)
        return {"choices": [{"message": {"content": "ok"}}]}

    monkeypatch.setattr(OpenAICompatTranslator, "_post_json", fake_post)
    translator = OpenAICompatTranslator("https://api.example.com/v1", "sk-x", "gpt-4o-mini", 30)
    out = _run(translator.complete_with_image("看图", "system", [IMAGE]))

    assert out == "ok"
    data_url = captured["messages"][1]["content"][0]["image_url"]["url"]
    assert data_url.startswith("data:image/jpeg;base64,")
    assert base64.b64decode(data_url.split(",", 1)[1]) == b"\xff\xd8\xfffake"
    assert captured["messages"][1]["content"][1] == {"type": "text", "text": "看图"}
    assert captured["messages"][0] == {"role": "system", "content": "system"}
    assert captured["temperature"] == 0.1
    # 与 complete 一致：不传 max_tokens（兼容端点对该字段口径不一）
    assert "max_tokens" not in captured


def test_anthropic_image_payload(monkeypatch):
    from app.services.translate.anthropic import AnthropicTranslator

    captured = {}

    async def fake_post(self, payload):
        captured.update(payload)
        return {"content": [{"type": "text", "text": "ok"}]}

    monkeypatch.setattr(AnthropicTranslator, "_post_json", fake_post)
    translator = AnthropicTranslator("https://api.example.com", "sk-x", "claude-x", 30)
    out = _run(translator.complete_with_image("看图", "system", [IMAGE]))

    assert out == "ok"
    image_block, text_block = captured["messages"][0]["content"]
    assert image_block == {
        "type": "image",
        "source": {
            "type": "base64",
            "media_type": "image/jpeg",
            "data": base64.b64encode(b"\xff\xd8\xfffake").decode("ascii"),
        },
    }
    assert text_block == {"type": "text", "text": "看图"}
    assert captured["system"] == "system" and captured["max_tokens"] >= 2048


def test_codex_image_input(monkeypatch):
    from openai_codex import ImageInput, TextInput
    from app.services.translate.codex import CodexTranslator

    captured = {}

    async def fake_run(self, prompt):
        captured["input"] = prompt
        return "ok"

    monkeypatch.setattr(CodexTranslator, "_run_codex", fake_run)
    translator = CodexTranslator(30)
    out = _run(translator.complete_with_image("看图", "system", [IMAGE]))

    assert out == "ok"
    text_input, image_input = captured["input"]
    assert isinstance(text_input, TextInput) and text_input.text == "system\n\n看图"
    assert isinstance(image_input, ImageInput)
    assert image_input.url.startswith("data:image/jpeg;base64,")


def test_claude_code_writes_temp_image_and_authorizes_dir(monkeypatch):
    import os
    from app.services.translate.claude_code import ClaudeCodeTranslator

    captured = {"existed_during_call": None, "dir": None}

    async def fake_run_cli(self, prompt, extra_args=()):
        captured["prompt"] = prompt
        captured["extra_args"] = extra_args
        # 提示里给出的图片路径在调用期间真实存在
        path = prompt.rsplit("\n", 1)[-1].strip()
        captured["existed_during_call"] = os.path.isfile(path)
        captured["dir"] = os.path.dirname(path)
        return "ok"

    monkeypatch.setattr(ClaudeCodeTranslator, "_run_cli", fake_run_cli)
    translator = ClaudeCodeTranslator(30)
    out = _run(translator.complete_with_image("看图", "system", [IMAGE]))

    assert out == "ok"
    assert captured["existed_during_call"] is True
    assert captured["prompt"].startswith("system\n\n看图")
    # 临时目录经 --add-dir 授权（headless 下 Read 读不到工作目录外的文件）
    assert captured["extra_args"] == ("--add-dir", captured["dir"])
    # 调用结束临时目录已清理
    assert not os.path.exists(captured["dir"])


def test_claude_code_cleans_temp_dir_on_failure(monkeypatch):
    import os
    from app.services.translate.claude_code import ClaudeCodeTranslator

    captured = {}

    async def fake_run_cli(self, prompt, extra_args=()):
        captured["dir"] = os.path.dirname(prompt.rsplit("\n", 1)[-1].strip())
        raise RuntimeError("cli crashed")

    monkeypatch.setattr(ClaudeCodeTranslator, "_run_cli", fake_run_cli)
    with pytest.raises(RuntimeError):
        _run(ClaudeCodeTranslator(30).complete_with_image("看图", "system", [IMAGE]))
    assert captured["dir"] and not os.path.exists(captured["dir"])


def test_detect_image_type():
    from app.api.nutrition_scan import detect_image_type

    assert detect_image_type(b"\xff\xd8\xff\xe0") == "image/jpeg"
    assert detect_image_type(b"\x89PNG\r\n\x1a\n\x00") == "image/png"
    assert detect_image_type(b"GIF89a\x00") == "image/gif"
    assert detect_image_type(b"RIFF\x00\x00\x00\x00WEBPVP8 ") == "image/webp"
    assert detect_image_type(b"RIFF\x00\x00\x00\x00WAVEfmt ") is None
    assert detect_image_type(b"") is None
    assert detect_image_type(json.dumps({"a": 1}).encode()) is None
