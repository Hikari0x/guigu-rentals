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


class HousePublishRequest(BaseModel):
    """发布房源（登录即可发布）。"""

    houseTitle: str = Field(min_length=1, max_length=120, description="房源标题")
    address: str = Field(min_length=1, max_length=120, description="小区/地址")
    rentArea: str = Field(default="", max_length=40, description="面积展示，如 42㎡")
    areaValue: float = Field(gt=0, description="面积数值（用于排序）")
    rentPrice: float = Field(gt=0, description="月租金数值")
    provinceCode: str = Field(min_length=1, description="省份编码")
    cityCode: str = Field(min_length=1, description="城市编码")
    districtCode: str = Field(min_length=1, description="区县编码")
    paymentType: str = Field(default="月付", description="付款方式")
    tags: list[str] = Field(default_factory=list, description="标签")
    housePicture: list[str] = Field(default_factory=list, description="图片 URL，留空使用默认图")


class HouseUpdateRequest(HousePublishRequest):
    """编辑房源：houseId 必填，其余字段可选覆盖。"""

    houseId: str = Field(min_length=1, description="房源 id")


class ReservationStatusRequest(BaseModel):
    """预约状态流转：id + 目标状态。

    - cancelled：预约人可把 pending/confirmed 的预约取消；
    - confirmed/completed：仅房源房东可操作（pending→confirmed→completed）。
    """

    id: int = Field(gt=0, description="预约记录 id")
    status: str = Field(description="目标状态：cancelled/confirmed/completed")


class FavoriteRequest(BaseModel):
    houseId: str = Field(min_length=1, description="房源 id")


class BrowseHistoryRequest(BaseModel):
    houseId: str = Field(min_length=1, description="房源 id")


class UserProfileRequest(BaseModel):
    """更新用户资料。"""

    nickname: str = Field(min_length=1, max_length=50, description="昵称")
    avatar: str = Field(default="", description="头像 URL")


# ---------- 登录响应 ----------
class TokenData(BaseModel):
    token: str
