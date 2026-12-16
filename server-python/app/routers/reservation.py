"""预约接口：预约看房、预约记录、状态流转（均需 token）。

状态机：pending 待确认 → confirmed 已确认 → completed 已完成；
预约人可在 pending/confirmed 阶段取消（cancelled）；房东可确认/完成预约。
"""
from __future__ import annotations

import json
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from ..auth import get_current_user_id
from ..database import get_db
from ..models import House, Reservation
from ..schemas import BookInfoRequest, ReservationStatusRequest, ok

router = APIRouter(tags=["租房预约"])

# 允许的流转：目标状态 -> 允许的当前状态集合
_TRANSITIONS: dict[str, set[str]] = {
    "cancelled": {"pending", "confirmed"},
    "confirmed": {"pending"},
    "completed": {"confirmed"},
}


def _history_item(r: Reservation, house: House | None) -> dict[str, Any]:
    """构造 IBookRentRoomList 单条记录。"""
    pics = json.loads(house.housePicture) if house else []
    return {
        "id": str(r.id),
        "date": r.date,
        "houseId": r.houseId,
        "img": pics[0] if pics else "",
        "title": house.houseTitle if house else "",
        "subTitle": house.address if house else "",
        "distanceInfo": None,
        "rentPrice": house.rentPriceListing if house else "",
        "comment": r.comment,
        "status": r.status,
    }


@router.post("/auth/house/reservation")
def book_house(
    payload: BookInfoRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """预约看房：校验房源存在后写入一条 pending 预约。"""
    if db.get(House, payload.houseId) is None:
        raise HTTPException(status_code=404, detail="房源不存在")
    record = Reservation(
        userId=user_id,
        houseId=payload.houseId,
        date=payload.date,
        name=payload.name,
        phone=payload.phone,
        comment=payload.comment,
        status="pending",
    )
    db.add(record)
    db.commit()
    db.refresh(record)
    return ok({"id": record.id})


@router.get("/auth/house/history")
def book_history(
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """查询当前用户的预约记录列表（含状态），按 id 倒序。"""
    rows = (
        db.query(Reservation, House)
        .outerjoin(House, Reservation.houseId == House.id)
        .filter(Reservation.userId == user_id)
        .order_by(Reservation.id.desc())
        .all()
    )
    return ok([_history_item(r, house) for r, house in rows])


@router.put("/auth/house/reservation/status")
def reservation_status(
    payload: ReservationStatusRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """预约状态流转。

    - cancelled（取消）：预约人本人操作，pending/confirmed 均可取消；
    - confirmed/completed（确认/完成）：仅房源房东（house.ownerId）操作。
    """
    record = db.get(Reservation, payload.id)
    if record is None:
        raise HTTPException(status_code=404, detail="预约记录不存在")

    # 先校验目标状态合法，再校验操作权限，最后校验状态流转。
    allowed_current = _TRANSITIONS.get(payload.status)
    if allowed_current is None:
        raise HTTPException(status_code=400, detail=f"不支持的目标状态 {payload.status}")

    house = db.get(House, record.houseId)
    is_booker = record.userId == user_id
    is_owner = house is not None and house.ownerId == user_id

    if payload.status == "cancelled":
        if not is_booker:
            raise HTTPException(status_code=403, detail="只能取消本人的预约")
    elif not is_owner:
        raise HTTPException(status_code=403, detail="只有房源房东可以操作该预约")

    if record.status not in allowed_current:
        raise HTTPException(status_code=400, detail=f"预约当前状态为 {record.status}，不能流转为 {payload.status}")

    record.status = payload.status
    db.commit()
    return ok({"id": record.id, "status": record.status})
