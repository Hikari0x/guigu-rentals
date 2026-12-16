"""只读展示页接口：/home/info、/service/info、/discover/info。"""
from __future__ import annotations

from fastapi import APIRouter

from .. import data
from ..schemas import ok

router = APIRouter(tags=["展示页"])


@router.get("/home/info")
def home_info() -> dict:
    """获取首页信息。"""
    return ok(data.home_info())


@router.get("/service/info")
def service_info() -> dict:
    """获取服务页信息。"""
    return ok(data.service_info())


@router.get("/discover/info")
def discover_info() -> dict:
    """获取发现页信息。"""
    return ok(data.discover_info())
