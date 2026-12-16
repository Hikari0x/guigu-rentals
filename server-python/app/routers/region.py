"""省市区联动接口：/province、/city、/area。"""
from __future__ import annotations

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import City, District, Province
from ..schemas import ok

router = APIRouter(tags=["地区联动"])


@router.get("/province")
def get_provinces(db: Session = Depends(get_db)) -> dict:
    """获取所有省份。"""
    rows = db.query(Province).order_by(Province.code).all()
    return ok([{"code": r.code, "name": r.name} for r in rows])


@router.get("/city")
def get_cities(
    provinceCode: str = Query(..., description="省份 code"),
    db: Session = Depends(get_db),
) -> dict:
    """根据省份 code 获取城市。"""
    rows = (
        db.query(City)
        .filter(City.provinceCode == provinceCode)
        .order_by(City.code)
        .all()
    )
    return ok(
        [
            {"code": r.code, "name": r.name, "provinceCode": r.provinceCode}
            for r in rows
        ]
    )


@router.get("/area")
def get_districts(
    cityCode: str = Query(..., description="城市 code"),
    db: Session = Depends(get_db),
) -> dict:
    """根据城市 code 获取区县。"""
    rows = (
        db.query(District)
        .filter(District.cityCode == cityCode)
        .order_by(District.code)
        .all()
    )
    return ok(
        [
            {
                "code": r.code,
                "name": r.name,
                "cityCode": r.cityCode,
                "provinceCode": r.provinceCode,
            }
            for r in rows
        ]
    )
