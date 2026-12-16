"""房源接口：/house/search、/house/detail、/house/nearbyHouses。"""
from __future__ import annotations

import json
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import asc, desc
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import House
from ..schemas import ok

router = APIRouter(tags=["房源"])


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
    orderBy: str | None = Query(None, description="area 或 price"),
    orderType: str | None = Query(None, description="desc 降序，其余升序"),
    db: Session = Depends(get_db),
) -> dict:
    """搜索房源：多条件筛选 + 排序 + 分页。

    对齐 apifox 参数说明：
      - orderBy 仅 area / price 有效，非法值按默认（租金升序）处理；
      - orderType 仅 'desc' 生效降序，其余升序。
    """
    q = db.query(House)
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
    """附近房源推荐：返回前 8 条 IRoomRecommendList。"""
    rows = db.query(House).order_by(House.id).limit(8).all()
    return ok([_card(h) for h in rows])
