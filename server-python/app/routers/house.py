"""房源接口：公开查询（search/detail/nearbyHouses）与房东端管理（发布/编辑/下架/我的发布）。

写操作鉴权：登录即可发布；编辑/下架仅限本人发布的房源（ownerId 校验）。
"""
from __future__ import annotations

import json
import time
import uuid
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import asc, desc
from sqlalchemy.orm import Session

from ..auth import get_current_user_id
from ..config import settings
from ..database import get_db
from ..models import House
from ..schemas import HousePublishRequest, HouseUpdateRequest, ok

router = APIRouter(tags=["房源"])

_STATIC = settings.ASSET_BASE_URL.rstrip("/")


def _static(path: str) -> str:
    return path if path.startswith("http") else f"{_STATIC}/{path.lstrip('/')}"


def _card(h: House) -> dict[str, Any]:
    """把 House ORM 转成列表卡片 IRentRoomItem。"""
    item: dict[str, Any] = {
        "id": h.id,
        "housePicture": json.loads(h.housePicture),
        "tags": json.loads(h.tags),
        "houseTitle": h.houseTitle,
        "address": h.address,
        "rentArea": h.rentArea,
        "rentPriceUnit": h.rentPriceUnit,
        "rentPriceListing": h.rentPriceListing,
    }
    if h.activity:
        item["activity"] = json.loads(h.activity)
    return item


def _published_detail(pics: list[str], area: str, price: str, payment: str) -> dict[str, Any]:
    """用户发布房源的详情扩展结构（对齐 IRentRoomDetail 子字段）。"""
    return {
        "housePicture": [{"spaceName": "房源实拍", "picList": pics}],
        "distance_info": {"distance": "距地铁 800m", "line": "1号线", "name": "近地铁口"},
        "rentTerm": {
            "checkInTime": "随时入住",
            "term": "可长租1年",
            "kitchen": "有",
            "lift": "有",
            "seeTime": "随时看房",
            "year": "年份待补充",
            "renovation": "装修待补充",
            "grounding": "集中供暖",
            "heating": "有",
            "green": "绿化率30%",
            "protection": "房屋空气质量已检测",
            "house": "房东直租",
        },
        "metaInfo": [
            {"name": "使用面积", "desc": area},
            {"name": "付款方式", "desc": payment},
        ],
        "discounts": [],
        "householdItem": [],
        "support": [
            {"image": _static("support/clean.jpg"), "title": "租期保洁服务", "subTitle": "每月1次公共区域"},
            {"image": _static("support/repair.jpg"), "title": "租期专业维修", "subTitle": "家电维修不额外收费"},
            {"image": _static("support/guard.jpg"), "title": "24小时云管家", "subTitle": "7×24小时在线服务"},
            {"image": _static("support/quality.jpg"), "title": "优质管家", "subTitle": "专属管家贴心服务"},
        ],
        "rentInfo": [],
        "rentPrice": price,
    }


def _default_pics(seed_key: str) -> list[str]:
    """未传图时按 id 确定性选取两张静态列表图，保证 URL 真实可达。"""
    n = sum(ord(c) for c in seed_key) % 10
    return [_static(f"house/list/{n}_1.jpg"), _static(f"house/list/{(n + 3) % 10}_1.jpg")]


def _apply_publish_fields(
    house: House, payload: HousePublishRequest, pics: list[str] | None = None
) -> None:
    """把发布/编辑请求的字段写入 ORM 实例（不含 id/ownerId/status/createdAt）。"""
    pictures = pics if pics else (payload.housePicture or _default_pics(payload.houseTitle))
    price_text = f"￥{int(payload.rentPrice)}"
    house.housePicture = json.dumps(pictures, ensure_ascii=False)
    house.tags = json.dumps(
        [{"name": t} for t in payload.tags] or [{"name": "近地铁"}, {"name": "随时入住"}],
        ensure_ascii=False,
    )
    house.houseTitle = payload.houseTitle
    house.address = payload.address
    house.rentArea = payload.rentArea or f"{payload.areaValue:g}㎡"
    house.rentPriceUnit = "元/月"
    house.rentPriceListing = price_text
    house.rentPrice = payload.rentPrice
    house.areaValue = payload.areaValue
    house.provinceCode = payload.provinceCode
    house.cityCode = payload.cityCode
    house.districtCode = payload.districtCode
    house.paymentType = payload.paymentType
    house.detail = json.dumps(
        _published_detail(pictures, house.rentArea, price_text, payload.paymentType),
        ensure_ascii=False,
    )


@router.get("/house/search")
def search_houses(
    page: int = Query(1, ge=1, description="页码，从1开始"),
    limit: int = Query(10, ge=1, le=100, description="每页条数"),
    provinceCode: str | None = Query(None),
    cityCode: str | None = Query(None),
    districtCode: str | None = Query(None),
    minRent: float | None = Query(None, ge=0),
    maxRent: float | None = Query(None, ge=0),
    paymentType: str | None = Query(None),
    keyword: str | None = Query(None, description="标题关键字"),
    orderBy: str | None = Query(None, description="area 或 price"),
    orderType: str | None = Query(None, description="desc 降序，其余升序"),
    db: Session = Depends(get_db),
) -> dict:
    """搜索房源：多条件筛选 + 关键字 + 排序 + 分页（只含在架房源）。"""
    q = db.query(House).filter(House.status == "onsale")
    if provinceCode:
        q = q.filter(House.provinceCode == provinceCode)
    if cityCode:
        q = q.filter(House.cityCode == cityCode)
    if districtCode:
        q = q.filter(House.districtCode == districtCode)
    if minRent is not None:
        q = q.filter(House.rentPrice >= minRent)
    if maxRent is not None:
        q = q.filter(House.rentPrice <= maxRent)
    if paymentType:
        q = q.filter(House.paymentType == paymentType)
    if keyword:
        q = q.filter(House.houseTitle.contains(keyword))

    # 排序：非法 orderBy 视为未指定，默认按租金。
    sort_field = House.areaValue if orderBy == "area" else House.rentPrice
    direction = desc if orderType == "desc" else asc
    q = q.order_by(direction(sort_field))

    total = q.count()
    rows = q.offset((page - 1) * limit).limit(limit).all()
    return ok({"records": [_card(h) for h in rows], "total": total})


@router.get("/house/detail")
def house_detail(
    id: str = Query(..., description="房源 id"),
    db: Session = Depends(get_db),
) -> dict:
    """房源详情：在卡片基础上合并 IRentRoomDetail 扩展字段。"""
    h = db.get(House, id)
    if h is None:
        raise HTTPException(status_code=404, detail="房源不存在")
    item = _card(h)
    item.update(json.loads(h.detail))
    return ok(item)


@router.get("/house/nearbyHouses")
def nearby_houses(db: Session = Depends(get_db)) -> dict:
    """附近房源推荐：返回前 8 条在架房源。"""
    rows = (
        db.query(House)
        .filter(House.status == "onsale")
        .order_by(House.id)
        .limit(8)
        .all()
    )
    return ok([_card(h) for h in rows])


# ---------- 房东端管理（需 token） ----------


def _get_owned_house(db: Session, house_id: str, user_id: int) -> House:
    """取房源并校验归属，非本人房源抛 403/404。"""
    house = db.get(House, house_id)
    if house is None:
        raise HTTPException(status_code=404, detail="房源不存在")
    if house.ownerId != user_id:
        raise HTTPException(status_code=403, detail="只能操作自己发布的房源")
    return house


@router.post("/auth/house/publish")
def publish_house(
    payload: HousePublishRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """发布房源：登录即可发布，生成 U 前缀时间可排序新 id。"""
    house = House(
        id=f"U{int(time.time() * 1000):013d}{uuid.uuid4().hex[:4].upper()}",
        ownerId=user_id,
        status="onsale",
        createdAt=int(time.time() * 1000),
    )
    _apply_publish_fields(house, payload)
    db.add(house)
    db.commit()
    db.refresh(house)
    return ok(_card(house))


@router.put("/auth/house/update")
def update_house(
    payload: HouseUpdateRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """编辑房源：仅限本人发布的房源，整表单覆盖更新。"""
    house = _get_owned_house(db, payload.houseId, user_id)
    _apply_publish_fields(house, payload)
    db.commit()
    db.refresh(house)
    return ok(_card(house))


@router.delete("/auth/house/delist")
def delist_house(
    id: str = Query(..., description="房源 id"),
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """下架房源：软删除（status 置 off），仅限本人发布。"""
    house = _get_owned_house(db, id, user_id)
    house.status = "off"
    db.commit()
    return ok({"id": house.id, "status": house.status})


@router.get("/auth/house/my")
def my_houses(
    page: int = Query(1, ge=1),
    limit: int = Query(10, ge=1, le=100),
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """我发布的房源（含已下架），按发布时间倒序，分页。"""
    q = db.query(House).filter(House.ownerId == user_id).order_by(House.createdAt.desc(), House.id.desc())
    total = q.count()
    rows = q.offset((page - 1) * limit).limit(limit).all()
    records: list[dict[str, Any]] = []
    for h in rows:
        item = _card(h)
        item.update(
            {
                "status": h.status,
                "paymentType": h.paymentType,
                "createdAt": h.createdAt,
                "provinceCode": h.provinceCode,
                "cityCode": h.cityCode,
                "districtCode": h.districtCode,
                "areaValue": float(h.areaValue),
                "rentPrice": float(h.rentPrice),
            }
        )
        records.append(item)
    return ok({"records": records, "total": total})
