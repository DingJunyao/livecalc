"""Anthropic 兼容后端（messages API，base_url 可指向兼容端点）。"""
import base64
import httpx
from typing import Sequence

from app.services.translate.base import (
    FOOD_TRANSLATION_SYSTEM_PROMPT,
    ImagePart,
)
from app.services.translate.openai_compat import OpenAICompatTranslator  # 复用 _build_prompt


class AnthropicTranslator:
    name = "anthropic"

    def __init__(self, base_url: str, api_key: str, model: str, timeout: int, batch_size: int = 50):
        self.base_url = base_url.rstrip("/")
        self.api_key = api_key
        self.model = model
        self.timeout = timeout
        self.batch_size = batch_size

    async def _post_json(self, payload: dict) -> dict:
        async with httpx.AsyncClient(timeout=self.timeout) as client:
            r = await client.post(
                f"{self.base_url}/v1/messages",
                headers={
                    "x-api-key": self.api_key,
                    "anthropic-version": "2023-06-01",
                    "content-type": "application/json",
                },
                json=payload,
            )
            r.raise_for_status()
            return r.json()

    async def complete(
        self, prompt: str, system_prompt: str, temperature: float = 0.4
    ) -> str:
        """通用补全（非翻译场景）。"""
        payload = {
            "model": self.model,
            "max_tokens": 2048,
            "temperature": temperature,
            "system": system_prompt,
            "messages": [{"role": "user", "content": prompt}],
        }
        data = await self._post_json(payload)
        return "".join(
            b.get("text", "") for b in data.get("content", []) if b.get("type") == "text")

    async def complete_with_image(
        self, prompt: str, system_prompt: str, images: Sequence[ImagePart]
    ) -> str:
        """多模态补全（messages API 的 image content block + 文本）。"""
        content: list = [
            {
                "type": "image",
                "source": {
                    "type": "base64",
                    "media_type": image.media_type,
                    "data": base64.b64encode(image.data).decode("ascii"),
                },
            }
            for image in images
        ]
        content.append({"type": "text", "text": prompt})
        payload = {
            "model": self.model,
            # 比 complete 的 2048 宽松：整张营养成分表的 JSON 输出可能上千 token
            "max_tokens": 4096,
            "temperature": 0.1,
            "system": system_prompt,
            "messages": [{"role": "user", "content": content}],
        }
        data = await self._post_json(payload)
        return "".join(
            b.get("text", "") for b in data.get("content", []) if b.get("type") == "text")

    async def translate_batch(self, texts: list[str], system_prompt: str = FOOD_TRANSLATION_SYSTEM_PROMPT) -> list[str]:
        results: list[str] = []
        for i in range(0, len(texts), self.batch_size):
            chunk = texts[i:i + self.batch_size]
            user_prompt = OpenAICompatTranslator._build_prompt(chunk)
            payload = {
                "model": self.model,
                "max_tokens": 2048,
                "system": system_prompt,
                "messages": [{"role": "user", "content": user_prompt}],
            }
            data = await self._post_json(payload)
            content = "".join(b.get("text", "") for b in data.get("content", []) if b.get("type") == "text")
            lines = [ln.strip() for ln in content.splitlines() if ln.strip()]
            for j in range(len(chunk)):
                results.append(lines[j] if j < len(lines) else "")
        return results

    async def health_check(self) -> bool:
        try:
            out = await self.translate_batch(["Water"])
            return bool(out and out[0])
        except Exception:
            return False
