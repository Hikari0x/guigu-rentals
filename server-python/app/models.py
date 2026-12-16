"""ORM 模型：房源、行政区、用户、验证码、预约记录、收藏、浏览历史。

首页/服务/发现页为只读展示数据，放在 data/ 静态种子模块中，不入库。
需要状态与查询的实体（房源筛选/排序、省市区联动、登录、预约、收藏）用真实表。
"""
from __future__ import annotations

from sqlalchemy import Column, Integer, Numeric, String, Text, UniqueConstraint

from .database import Base


class Province(Base):
    __tablename__ = "province"

    code = Column(String(20), primary_key=True)
    name = Column(String(50), nullable=False)


class City(Base):
    __tablename__ = "city"

    code = Column(String(20), primary_key=True)
    name = Column(String(50), nullable=False)
    provinceCode = Column(String(20), nullable=False, index=True)


class District(Base):
    __tablename__ = "district"

    code = Column(String(20), primary_key=True)
    name = Column(String(50), nullable=False)
    cityCode = Column(String(20), nullable=False, index=True)
    provinceCode = Column(String(20), nullable=False)


class House(Base):
    __tablename__ = "house"

    id = Column(String(40), primary_key=True)
    # 列表卡片字段（对齐 IRoomRecommendItem）
    housePicture = Column(Text, nullable=False)          # JSON 数组字符串（图片 URL）
    tags = Column(Text, nullable=False, default="[]")   # JSON 数组字符串
    houseTitle = Column(String(120), nullable=False)
    address = Column(String(120), nullable=False)
    rentArea = Column(String(40), nullable=False)
    rentPriceUnit = Column(String(20), nullable=False)   # 元/月
    rentPriceListing = Column(String(40), nullable=False)
    # 筛选/排序字段
    rentPrice = Column(Numeric(10, 2), nullable=False, index=True)
    areaValue = Column(Numeric(10, 2), nullable=False, index=True)
    provinceCode = Column(String(20), nullable=False, index=True)
    cityCode = Column(String(20), nullable=False, index=True)
    districtCode = Column(String(20), nullable=False, index=True)
    paymentType = Column(String(20), nullable=False, default="月付")
    activity = Column(Text, nullable=True)               # JSON 对象字符串（可选活动标签）
    # 房东与状态：ownerId 为空表示平台房源；status: onsale 上架 / off 下架
    ownerId = Column(Integer, nullable=True, index=True)
    status = Column(String(20), nullable=False, default="onsale", index=True)
    createdAt = Column(Integer, nullable=False, default=0)  # Unix 秒
    # 详情页扩展信息（JSON 字符串，结构对齐 IRentRoomDetail 各子结构）
    detail = Column(Text, nullable=False, default="{}")


class User(Base):
    __tablename__ = "user"

    id = Column(Integer, primary_key=True, autoincrement=True)
    phone = Column(String(20), nullable=False, unique=True, index=True)
    nickname = Column(String(50), nullable=False)
    avatar = Column(String(255), nullable=False, default="")


class SmsCode(Base):
    __tablename__ = "sms_code"

    phone = Column(String(20), primary_key=True)
    code = Column(String(10), nullable=False)
    expiresAt = Column(Integer, nullable=False)  # Unix 秒


class Reservation(Base):
    __tablename__ = "reservation"

    id = Column(Integer, primary_key=True, autoincrement=True)
    userId = Column(Integer, nullable=False, index=True)
    houseId = Column(String(40), nullable=False)
    date = Column(String(40), nullable=False)
    name = Column(String(50), nullable=False)
    phone = Column(String(20), nullable=False)
    comment = Column(String(255), nullable=False, default="")
    # 状态机：pending 待确认 / confirmed 已确认 / completed 已完成 / cancelled 已取消
    status = Column(String(20), nullable=False, default="pending", index=True)


class Favorite(Base):
    __tablename__ = "favorite"
    __table_args__ = (UniqueConstraint("userId", "houseId", name="uq_favorite_user_house"),)

    id = Column(Integer, primary_key=True, autoincrement=True)
    userId = Column(Integer, nullable=False, index=True)
    houseId = Column(String(40), nullable=False, index=True)
    createdAt = Column(Integer, nullable=False, default=0)  # Unix 秒


class BrowseHistory(Base):
    __tablename__ = "browse_history"
    __table_args__ = (UniqueConstraint("userId", "houseId", name="uq_history_user_house"),)

    id = Column(Integer, primary_key=True, autoincrement=True)
    userId = Column(Integer, nullable=False, index=True)
    houseId = Column(String(40), nullable=False, index=True)
    viewedAt = Column(Integer, nullable=False, default=0, index=True)  # Unix 秒
