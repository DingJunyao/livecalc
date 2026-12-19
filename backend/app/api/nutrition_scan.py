"""拍照读营养成分表（AI vision）端点。

- GET  /api/v1/nutrition/scan-label   当前用户能否使用（客户端据此显示入口与剩余次数）
- POST /api/v1/nutrition/scan-label   multipart：file = 营养成分表照片 → 结构化营养素

只识别不落库：结果回给前端填进营养编辑器，由用户核对后走既有的营养保存链路。
图片按文件头判断类型、限大小；压缩在客户端完成（后端不装图像库）。
"""
import asyncio
import logging
from typing import Optional

from fastapi import APIRouter, Depends, File, UploadFile
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.exceptions import LocalizedHTTPException
from app.core.security import get_current_user
from app.models.user import User
from app.services import ai_policy
from app.services.nutrition_label_scan import (
    RETRY_SUFFIX,
    SCOPE,
    SYSTEM_PROMPT,
    USER_PROMPT,
    extract_json,
    normalize_scan,
    scan_availability,
)
from app.services.translate.base import ImagePart

logger = logging.getLogger("nutrition_scan")
router = APIRouter()

MAX_IMAGE_BYTES = 6 * 1024 * 1024


def detect_image_type(data: bytes) -> Optional[str]:
    """按文件头判断图片类型（不信任客户端上报的 content_type）；不认识返回 None。"""
    if data.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if data.startswith((b"GIF87a", b"GIF89a")):
        return "image/gif"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "image/webp"
    return None


def _unavailable_error(info: dict) -> LocalizedHTTPException:
    reason = info.get("reason")
    if reason == "scope_disabled":
        return LocalizedHTTPException(status_code=403, message='管理员未开放拍照识别营养成分')
    if reason == "limit_reached":
        return LocalizedHTTPException(
            status_code=429, message='今天的 AI 使用次数已用完，明天再来吧～')
    if reason == "method_rule":
        return LocalizedHTTPException(
            status_code=400, message='你当前的 AI 使用方式是「规则组合」，不使用 AI，无法拍照识别')
    return LocalizedHTTPException(status_code=503, message='AI 服务未配置或不可用，请联系管理员')


def _build_vision_runner(creds: dict):
    """按策略凭据构造多模态补全函数 (prompt, system_prompt, images) -> 文本。"""
    from app.services.translate.registry import get_translator

    timeout = int(creds.get("timeout") or 90)
    translator = get_translator(creds["provider"], creds.get("section") or {}, timeout)
    runner = getattr(translator, "complete_with_image", None)
    if runner is None:
        raise LocalizedHTTPException(status_code=503, message='当前的 AI 服务不支持图片识别')
    return runner


@router.get("/scan-label")
async def scan_label_status(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """能否使用拍照识别；不可用时 reason 说明原因（前端据此隐藏入口或提示）。"""
    info = scan_availability(db, current_user)
    # creds 含 API 密钥，只留在服务端
    info.pop("creds", None)
    return info


@router.post("/scan-label")
async def scan_nutrition_label(
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """识别一张营养成分表照片，返回营养素 / 基准 / 警告（不落库）。"""
    info = scan_availability(db, current_user)
    if not info["available"]:
        raise _unavailable_error(info)
    creds = info["creds"]
    method, provider = creds["method"], creds["provider"]
    timeout = int(creds.get("timeout") or 90)
    runner = _build_vision_runner(creds)

    content = await file.read()
    media_type = detect_image_type(content)
    if media_type is None:
        raise LocalizedHTTPException(
            status_code=400, message='图片无法识别，仅支持 JPEG、PNG、WebP、GIF 格式')
    if len(content) > MAX_IMAGE_BYTES:
        raise LocalizedHTTPException(
            status_code=413, message='图片过大（超过 {max} MB），请压缩后重试',
            max=MAX_IMAGE_BYTES // (1024 * 1024))

    images = [ImagePart(media_type=media_type, data=content)]
    for attempt in range(2):
        prompt = USER_PROMPT + (RETRY_SUFFIX if attempt else "")
        try:
            text = await asyncio.wait_for(
                runner(prompt, SYSTEM_PROMPT, images), timeout=timeout + 5)
        except Exception as e:  # noqa: BLE001
            logger.warning(
                "营养成分表识别失败 user=%s provider=%s attempt=%s: %s",
                current_user.id, provider, attempt + 1, e)
            ai_policy.record_usage(db, current_user.id, SCOPE, method, provider, "error")
            raise LocalizedHTTPException(status_code=502, message='AI 识别失败，请稍后重试')

        raw = extract_json(text)
        if raw is None:
            continue
        if not raw.get("nutrients") and raw.get("error"):
            # 模型确实看过图但没找到营养成分表：调用已发生，照样计一次用量
            ai_policy.record_usage(db, current_user.id, SCOPE, method, provider, "fallback")
            raise LocalizedHTTPException(
                status_code=422, message='图片里没有找到营养成分表，请对准包装上的营养成分表重拍')
        result = normalize_scan(raw)
        if result["nutrients"]:
            ai_policy.record_usage(db, current_user.id, SCOPE, method, provider, "ok")
            return {**result, "method": method, "provider": provider}

    ai_policy.record_usage(db, current_user.id, SCOPE, method, provider, "fallback")
    raise LocalizedHTTPException(
        status_code=502, message='未能识别出营养成分，请换一张更清晰、正对标签的照片重试')
