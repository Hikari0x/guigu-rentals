"""收藏与浏览历史接口（均需 token）。

收藏为 toggle 语义：重复收藏即取消；浏览历史按 (userId, houseId) 去重，
重复浏览仅刷新时间。两者均分页返回。
"""
from __future__ import annotations

import time
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from ..auth import get_current_user_id
from ..database import get_db
from ..models import BrowseHistory, Favorite, House
from ..schemas import BrowseHistoryRequest, FavoriteRequest, ok
from .house import _card

router = APIRouter(tags=["收藏与浏览历史"])


def _require_house(db: Session, house_id: str) -> House:
    house = db.get(House, house_id)
    if house is None:
        raise HTTPException(status_code=404, detail="房源不存在")
    return house


# ---------- 收藏 ----------


@router.post("/auth/house/favorite")
def toggle_favorite(
    payload: FavoriteRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """收藏/取消收藏（toggle）：返回收藏后的状态。"""
    _require_house(db, payload.houseId)
    existing = (
        db.query(Favorite)
        .filter(Favorite.userId == user_id, Favorite.houseId == payload.houseId)
        .first()
    )
    if existing is not None:
        db.delete(existing)
        db.commit()
        return ok({"houseId": payload.houseId, "favorited": False})
    db.add(Favorite(userId=user_id, houseId=payload.houseId, createdAt=int(time.time() * 1000)))
    db.commit()
    return ok({"houseId": payload.houseId, "favorited": True})


@router.get("/auth/house/favorite/ids")
def favorite_ids(
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """当前用户全部收藏的房源 id（供客户端维护收藏状态缓存）。"""
    rows = (
        db.query(Favorite.houseId)
        .filter(Favorite.userId == user_id)
        .order_by(Favorite.id.desc())
        .all()
    )
    return ok({"ids": [row[0] for row in rows]})


@router.get("/auth/house/favorites")
def favorite_list(
    page: int = Query(1, ge=1),
    limit: int = Query(10, ge=1, le=100),
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """我的收藏列表（在架房源），按收藏时间倒序分页。"""
    q = (
        db.query(Favorite, House)
        .join(House, Favorite.houseId == House.id)
        .filter(Favorite.userId == user_id, House.status == "onsale")
        .order_by(Favorite.id.desc())
    )
    total = q.count()
    rows = q.offset((page - 1) * limit).limit(limit).all()
    records: list[dict[str, Any]] = []
    for fav, house in rows:
        item = _card(house)
        item["favoritedAt"] = fav.createdAt
        records.append(item)
    return ok({"records": records, "total": total})


@router.delete("/auth/house/favorite/{house_id}")
def remove_favorite(
    house_id: str,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """移除收藏（幂等）：返回是否实际移除。"""
    existing = (
        db.query(Favorite)
        .filter(Favorite.userId == user_id, Favorite.houseId == house_id)
        .first()
    )
    if existing is None:
        return ok({"houseId": house_id, "removed": False})
    db.delete(existing)
    db.commit()
    return ok({"houseId": house_id, "removed": True})


# ---------- 浏览历史 ----------


@router.post("/auth/house/browseHistory")
def record_browse(
    payload: BrowseHistoryRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """记录浏览历史：同房重复浏览仅刷新时间（去重）。"""
    _require_house(db, payload.houseId)
    existing = (
        db.query(BrowseHistory)
        .filter(BrowseHistory.userId == user_id, BrowseHistory.houseId == payload.houseId)
        .first()
    )
    now = int(time.time() * 1000)
    if existing is not None:
        existing.viewedAt = now
    else:
        db.add(BrowseHistory(userId=user_id, houseId=payload.houseId, viewedAt=now))
    db.commit()
    return ok({"houseId": payload.houseId, "viewedAt": now})


@router.get("/auth/house/browseHistory")
def browse_history_list(
    page: int = Query(1, ge=1),
    limit: int = Query(10, ge=1, le=100),
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """我的浏览历史（在架房源），按浏览时间倒序分页。"""
    q = (
        db.query(BrowseHistory, House)
        .join(House, BrowseHistory.houseId == House.id)
        .filter(BrowseHistory.userId == user_id, House.status == "onsale")
        .order_by(BrowseHistory.viewedAt.desc(), BrowseHistory.id.desc())
    )
    total = q.count()
    rows = q.offset((page - 1) * limit).limit(limit).all()
    return ok({"records": [_card(house) for _, house in rows], "total": total})
