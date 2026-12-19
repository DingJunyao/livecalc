# backend/app/api/usda_admin.py
"""USDA 管理路由（admin only）：下载 / 上传 / 任务 / 统计 / 未映射清单。"""
import io
import json
import logging
import traceback
import zipfile

from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, BackgroundTasks, Request
from sqlalchemy.orm import Session

from pydantic import BaseModel

from app.config import settings
from app.core.database import get_db, SessionLocal
from app.core.i18n import api_message
from app.core.security import get_current_admin_user
from app.models.usda import UsdaFood, UsdaFoodNutrient, UsdaTask, TranslationConfig
from app.services.usda.importer import UsdaImporter
from app.services.usda.parser import parse_usda_food, dedupe_foods
from app.services.usda.index_manager import build_usda_index
from app.services.translate.registry import find_provider_section, get_translator
from app.services.translate.task import TranslateTask
from app.services.translate.nutrient_task import TranslateNutrientsTask
from app.core.exceptions import LocalizedHTTPException

router = APIRouter()


DEFAULT_TRANSLATION_CONFIG = {
    "ai": {"providers": {
        "claude_code": {"enabled": False},
        "codex": {"enabled": False},
        "openai": {"enabled": False, "base_url": "https://api.openai.com/v1", "api_key": "", "model": "gpt-4o-mini"},
        "anthropic": {"enabled": False, "base_url": "https://api.anthropic.com", "api_key": "", "model": "claude-sonnet-4-6"},
    }},
    "machine": {"providers": {
        "baidu": {"enabled": False, "appid": "", "secret": ""},
        "aliyun": {"enabled": False, "access_key_id": "", "access_key_secret": ""},
        "deepl": {"enabled": False, "auth_key": ""},
    }},
    # 餐食推荐（AI 组合层）与 AI 使用策略（全局；用户级见 user_ai_settings）
    "meal_plan": {"provider": "claude_code", "timeout_seconds": 120},
    # 拍照读营养成分表（AI vision）：照片会发给 AI 服务商，可单独关闭；
    # provider 留空 = 跟随 meal_plan.provider；daily_limit 为 None = 跟随 ai_policy.daily_ai_limit
    "nutrition_scan": {
        "enabled": True,
        "provider": "",
        "timeout_seconds": 90,
        "daily_limit": None,
    },
    "ai_policy": {
        "default_method": "system_ai",
        "allow_user_choice": True,
        "allow_byok": True,
        "allow_custom_base_url": False,
        "daily_ai_limit": 20,
        "show_ai_badge": True,
    },
}


def _deep_merge(base: dict, override: dict) -> dict:
    """递归合并：override 覆盖 base；两侧都是 dict 时下钻，否则整体替换。"""
    for key, value in (override or {}).items():
        if isinstance(value, dict) and isinstance(base.get(key), dict):
            _deep_merge(base[key], value)
        else:
            base[key] = value
    return base


def _merge_default_config(stored: dict) -> dict:
    """把默认值补齐进已存储配置（递归合并，已有值优先）。

    必须递归：早期实现（a）整块替换 provider 会丢掉存储里没写的默认字段；
    （b）`key not in merged` 的判据让 meal_plan / ai_policy 这类**默认里已存在**
    的区块读回默认值——管理员保存的策略每次 GET 都被悄悄回滚。
    """
    import copy

    return _deep_merge(copy.deepcopy(DEFAULT_TRANSLATION_CONFIG), stored or {})


def get_stored_translation_config(db: Session) -> TranslationConfig:
    """获取翻译配置，不存在则创建默认。"""
    cfg = db.query(TranslationConfig).first()
    if not cfg:
        cfg = TranslationConfig(config=DEFAULT_TRANSLATION_CONFIG)
        db.add(cfg); db.commit(); db.refresh(cfg)
    else:
        cfg.config = _merge_default_config(cfg.to_dict())
        db.commit()
        db.refresh(cfg)
    return cfg


class TranslationConfigUpdate(BaseModel):
    config: dict


class TranslateRequest(BaseModel):
    provider: str


class TestConnectionRequest(BaseModel):
    provider: str


@router.get("/usda/statistics")
async def usda_statistics(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    from sqlalchemy import func

    total = db.query(func.count(UsdaFood.id)).scalar() or 0
    translated = (
        db.query(func.count(UsdaFood.id))
        .filter(UsdaFood.translate_status == "done")
        .scalar()
        or 0
    )
    pending = (
        db.query(func.count(UsdaFood.id))
        .filter(UsdaFood.translate_status == "pending")
        .scalar()
        or 0
    )
    error = (
        db.query(func.count(UsdaFood.id))
        .filter(UsdaFood.translate_status == "error")
        .scalar()
        or 0
    )
    nutrients = db.query(func.count(UsdaFoodNutrient.id)).scalar() or 0
    unmapped = (
        db.query(func.count(UsdaFoodNutrient.id))
        .filter(UsdaFoodNutrient.name_zh.is_(None))
        .scalar()
        or 0
    )
    return {
        "total": total,
        "translated": translated,
        "pending": pending,
        "error": error,
        "nutrients": nutrients,
        "unmapped_nutrients": unmapped,
    }


@router.get("/usda/unmapped-nutrients")
async def unmapped_nutrients(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    from sqlalchemy import distinct

    names = [
        r[0]
        for r in db.query(distinct(UsdaFoodNutrient.name))
        .filter(UsdaFoodNutrient.name_zh.is_(None))
        .all()
    ]
    return {"names": sorted(names), "count": len(names)}


def _do_download(db_factory, task_id, datasets):
    """后台任务：下载 → 入库 → 重建索引 → 更新 task。

    task 由调用方（POST /usda/download）预先创建并把 id 返回给前端，
    此处按 id 取回记录更新；极端情况下记录丢失则现场兜底新建。
    """
    db = db_factory()
    task = db.query(UsdaTask).get(task_id) if task_id else None
    if task is None:
        task = UsdaTask(task_type="download", status="running")
        db.add(task)
        db.commit()
        db.refresh(task)
    try:
        from app.services.usda.downloader import download_all

        foods = download_all(datasets)
        result = UsdaImporter(db).import_entries(foods)
        build_usda_index(db)
        task.status = "success"
        task.progress = {"foods": len(foods), **result}
    except Exception as e:
        logging.getLogger(__name__).exception("USDA 下载任务失败")
        task.status = "failed"
        task.error_log = traceback.format_exc()
    finally:
        db.commit()
        db.close()


@router.post("/usda/download")
async def usda_download(
    background_tasks: BackgroundTasks,
    datasets: str | None = None,
    request: Request = None,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    ds_list = datasets.split(",") if datasets else None
    # 先建 task 拿 id 返回前端，便于立即入列 + 轮询；后台任务按 id 更新该记录
    task = UsdaTask(task_type="download", status="running")
    db.add(task)
    db.commit()
    db.refresh(task)
    background_tasks.add_task(_do_download, SessionLocal, task.id, ds_list)
    return {"task_id": task.id, "message": api_message(request, "下载任务已启动")}


@router.post("/usda/upload")
async def usda_upload(
    background_tasks: BackgroundTasks,
    file: UploadFile = File(...),
    request: Request = None,
    current_user=Depends(get_current_admin_user),
    db: Session = Depends(get_db),
):
    content = await file.read()
    try:
        with zipfile.ZipFile(io.BytesIO(content)) as zf:
            json_name = next(n for n in zf.namelist() if n.endswith(".json"))
            with zf.open(json_name) as f:
                data = json.load(f)
    except Exception as e:
        raise LocalizedHTTPException(status_code=400, message='无法解析上传文件: {e}', e=e)
    key_map = {"FoundationFoods": "foundation", "SRLegacyFoods": "sr_legacy"}
    foods = []
    for key, dtype in key_map.items():
        if key in data:
            foods.extend(parse_usda_food(r, data_type=dtype) for r in data[key] if r is not None)
    deduped = dedupe_foods(foods)

    # 先建 task 拿 id 返回前端，后台任务按 id 更新该记录
    task = UsdaTask(task_type="upload", status="running")
    db.add(task)
    db.commit()
    db.refresh(task)
    upload_task_id = task.id

    def _run():
        d = SessionLocal()
        t = d.query(UsdaTask).get(upload_task_id)
        if t is None:
            t = UsdaTask(task_type="upload", status="running")
            d.add(t)
            d.commit()
            d.refresh(t)
        try:
            res = UsdaImporter(d).import_entries(deduped)
            build_usda_index(d)
            t.status = "success"
            t.progress = {"foods": len(deduped), **res}
        except Exception as e:
            logging.getLogger(__name__).exception("USDA 上传任务失败")
            t.status = "failed"
            t.error_log = traceback.format_exc()
        finally:
            d.commit()
            d.close()

    background_tasks.add_task(_run)
    return {
        "task_id": upload_task_id,
        "message": api_message(request, "上传解析任务已启动"),
        "foods_parsed": len(deduped),
    }


@router.get("/usda/task")
async def usda_task(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    latest = db.query(UsdaTask).order_by(UsdaTask.id.desc()).first()
    if not latest:
        return {"task_type": None, "status": "idle"}
    return {
        "id": latest.id,
        "task_type": latest.task_type,
        "status": latest.status,
        "progress": latest.progress,
        "provider": latest.provider,
        "error_log": latest.error_log,
    }


def _usda_task_dict(t: UsdaTask) -> dict:
    """USDA 任务序列化（列表 / 单条端点共用）。"""
    return {
        "id": t.id,
        "task_type": t.task_type,
        "status": t.status,
        "progress": t.progress,
        "provider": t.provider,
        "error_log": t.error_log,
        "created_at": t.created_at.isoformat() if t.created_at else None,
        "updated_at": t.updated_at.isoformat() if t.updated_at else None,
    }


@router.get("/usda/tasks")
async def usda_tasks(
    limit: int = 20,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    """USDA 任务列表（按 id 倒序），供数据维护页任务列表展示。"""
    rows = (
        db.query(UsdaTask)
        .order_by(UsdaTask.id.desc())
        .limit(max(1, min(limit, 100)))
        .all()
    )
    return [_usda_task_dict(t) for t in rows]


@router.get("/usda/tasks/{task_id}")
async def usda_task_by_id(
    task_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    """单条 USDA 任务（前端轮询用）。"""
    t = db.query(UsdaTask).get(task_id)
    if not t:
        raise LocalizedHTTPException(status_code=404, message='任务不存在')
    return _usda_task_dict(t)


@router.get("/translation-config")
async def get_translation_config(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    return get_stored_translation_config(db).to_dict()


@router.put("/translation-config")
async def put_translation_config(
    body: TranslationConfigUpdate,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_admin_user),
):
    cfg = get_stored_translation_config(db)
    # 递归合并而非整份替换：旧前端（GET 只拿到 ai/machine 的版本）提交残缺结构时，
    # 不会把 meal_plan / ai_policy 等区块从库里抹掉。
    cfg.config = _deep_merge(cfg.to_dict(), body.config or {})
    db.commit()
    db.refresh(cfg)
    return cfg.to_dict()


@router.post("/usda/translate")
async def usda_translate(
    body: TranslateRequest,
    background_tasks: BackgroundTasks,
    request: Request,
    current_user=Depends(get_current_admin_user),
    db: Session = Depends(get_db),
):
    cfg = get_stored_translation_config(db).to_dict()
    if not find_provider_section(cfg, body.provider):
        raise LocalizedHTTPException(status_code=400, message='未配置 provider: {provider}', provider=body.provider)

    async def _run():
        d = SessionLocal()
        try:
            await TranslateTask(d).run(
                provider=body.provider,
                config_dict=get_stored_translation_config(d).to_dict(),
            )
            build_usda_index(d)
        finally:
            d.close()

    background_tasks.add_task(_run)
    return {"message": api_message(request, "翻译任务已启动（{provider}）", provider=body.provider)}


class TranslateNutrientsRequest(BaseModel):
    provider: str


@router.post("/usda/translate-nutrients")
async def usda_translate_nutrients(
    body: TranslateNutrientsRequest,
    background_tasks: BackgroundTasks,
    request: Request,
    current_user=Depends(get_current_admin_user),
    db: Session = Depends(get_db),
):
    """用 AI 翻译未映射营养素名（缩写/脂肪酸记号等需营养学知识）。"""
    cfg = get_stored_translation_config(db).to_dict()
    if not find_provider_section(cfg, body.provider):
        raise LocalizedHTTPException(status_code=400, message='未配置 provider: {provider}', provider=body.provider)

    async def _run_nutrients():
        d = SessionLocal()
        try:
            await TranslateNutrientsTask(d).run(
                provider=body.provider,
                config_dict=get_stored_translation_config(d).to_dict(),
            )
        except Exception:
            logging.getLogger(__name__).exception("营养素翻译后台任务失败")
        finally:
            d.close()
    background_tasks.add_task(_run_nutrients)
    return {"message": api_message(request, "营养素翻译任务已启动（{provider}）", provider=body.provider)}


@router.post("/translation-config/test")
async def translation_config_test(
    body: TestConnectionRequest,
    current_user=Depends(get_current_admin_user),
    db: Session = Depends(get_db),
):
    cfg = get_stored_translation_config(db).to_dict()
    section = find_provider_section(cfg, body.provider)
    if not section:
        raise LocalizedHTTPException(status_code=400, message='未配置 provider: {provider}', provider=body.provider)
    translator = get_translator(body.provider, section, timeout=settings.translate_http_timeout)
    try:
        out = await translator.translate_batch(["Water"])
        ok = bool(out and out[0])
        detail = "连接成功" if ok else f"调用成功但无有效译文：{out[:3]}"
    except Exception as e:
        ok = False
        detail = f"{type(e).__name__}: {e}"
    return {"provider": body.provider, "ok": ok, "detail": detail}
