"""预约接口：/auth/house/reservation、/auth/house/history（均需 token）。

预约记录真实入库；history 返回 IBookRentRoomList，联表补齐房源标题与图片。
"""
from __future__ import annotations

import json
from typing import Any

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..auth import get_current_user_id
from ..database import get_db
from ..models import House, Reservation
from ..schemas import BookInfoRequest, ok

router = APIRouter(tags=["租房预约"])


@router.post("/auth/house/reservation")
def book_house(
    payload: BookInfoRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """预约看房：写入一条预约记录。"""
    record = Reservation(
        userId=user_id,
        houseId=payload.houseId,
        date=payload.date,
        name=payload.name,
        phone=payload.phone,
        comment=payload.comment,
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
    """查询当前用户的预约记录列表，按 id 倒序。"""
    rows = (
        db.query(Reservation, House)
        .outerjoin(House, Reservation.houseId == House.id)
        .filter(Reservation.userId == user_id)
        .order_by(Reservation.id.desc())
        .all()
    )
    result: list[dict[str, Any]] = []
    for r, house in rows:
        pics = json.loads(house.housePicture) if house else []
        result.append(
            {
                "id": str(r.id),
                "date": r.date,
                "houseId": r.houseId,
                "img": pics[0] if pics else "",
                "title": house.houseTitle if house else "",
                "subTitle": house.address if house else "",
                "distanceInfo": None,
                "rentPrice": house.rentPriceListing if house else "",
                "comment": r.comment,
            }
        )
    return ok(result)
