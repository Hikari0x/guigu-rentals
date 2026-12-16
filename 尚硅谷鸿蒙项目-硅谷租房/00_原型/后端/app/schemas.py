"""Pydantic v2 模型：请求体与统一响应包装。

响应数据多来自前端 TS 接口定义（IHomeData/IServiceData/IDiscoverData/
IRentRoomDetail 等），字段保持原名（含下划线与大驼峰混用），以兼容鸿蒙客户端。
"""
from __future__ import annotations

from typing import Any, Generic, TypeVar

from pydantic import BaseModel, Field

T = TypeVar("T")


class Response(BaseModel, Generic[T]):
    """公共响应包装：对齐前端 ResponseType<T>。"""

    code: int = 200
    message: str = "success"
    data: T
    ok: bool = True


def ok(data: Any, message: str = "success") -> dict[str, Any]:
    """构造成功响应字典。"""
    return {"code": 200, "message": message, "data": data, "ok": True}


# ---------- 请求体 ----------
class SmsCodeRequest(BaseModel):
    phone: str = Field(min_length=1, description="手机号")


class LoginRequest(BaseModel):
    phone: str = Field(min_length=1, description="手机号")
    code: str = Field(min_length=1, description="验证码")


class BookInfoRequest(BaseModel):
    """对齐 IBookInfo。"""

    name: str = Field(default="", description="联系人")
    date: str = Field(default="", description="预约日期")
    houseId: str = Field(min_length=1, description="房源 id")
    phone: str = Field(default="", description="联系电话")
    comment: str = Field(default="", description="备注")


# ---------- 登录响应 ----------
class TokenData(BaseModel):
    token: str
