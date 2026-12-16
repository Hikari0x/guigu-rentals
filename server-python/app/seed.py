"""种子数据：真实入库的省市区、房源（含详情）、演示用户。

幂等：重复调用不会产生重复记录（按主键存在即跳过）。
所有写入走 SQLAlchemy Session，测试与生产同样路径。
"""
from __future__ import annotations

import json
import time
from typing import Any

from sqlalchemy.orm import Session

from .config import settings
from .models import City, District, House, Province, User

_IMG = settings.ASSET_BASE_URL.rstrip("/")


def _url(path: str) -> str:
    return path if path.startswith("http") else f"{_IMG}/{path.lstrip('/')}"


# ---------- 行政区 ----------
PROVINCES = [
    {"code": "11", "name": "北京市"},
    {"code": "31", "name": "上海市"},
    {"code": "44", "name": "广东省"},
    {"code": "33", "name": "浙江省"},
]

CITIES = [
    {"code": "1101", "name": "北京市", "provinceCode": "11"},
    {"code": "3101", "name": "上海市", "provinceCode": "31"},
    {"code": "4401", "name": "广州市", "provinceCode": "44"},
    {"code": "4403", "name": "深圳市", "provinceCode": "44"},
    {"code": "3301", "name": "杭州市", "provinceCode": "33"},
]

DISTRICTS = [
    {"code": "110105", "name": "朝阳区", "cityCode": "1101", "provinceCode": "11"},
    {"code": "110108", "name": "海淀区", "cityCode": "1101", "provinceCode": "11"},
    {"code": "110112", "name": "通州区", "cityCode": "1101", "provinceCode": "11"},
    {"code": "440305", "name": "南山区", "cityCode": "4403", "provinceCode": "44"},
    {"code": "330106", "name": "西湖区", "cityCode": "3301", "provinceCode": "33"},
]


def _detail_payload(house_id: str, area: str, price: str) -> dict[str, Any]:
    """构造房源详情结构，对齐 IRentRoomDetail 的子字段。"""
    return {
        "housePicture": [
            {
                "spaceName": "主卧",
                "picList": [_url(f"house/{house_id}/main1.jpg"), _url(f"house/{house_id}/main2.jpg")],
            },
            {"spaceName": "客厅", "picList": [_url(f"house/{house_id}/living.jpg")]},
            {"spaceName": "厨房", "picList": [_url(f"house/{house_id}/kitchen.jpg")]},
        ],
        "distance_info": {"distance": "距地铁 500m", "line": "10号线", "name": "团结湖站"},
        "rentTerm": {
            "checkInTime": "随时入住",
            "term": "可长租1年|可长租2年",
            "kitchen": "有",
            "lift": "有",
            "seeTime": "随时看房",
            "year": "2022年建成",
            "renovation": "精装修",
            "grounding": "集中供暖",
            "heating": "有",
            "green": "绿化率30%",
            "protection": "房屋空气质量已检测",
            "house": "朝阳·福瑞公寓1号楼",
        },
        "metaInfo": [
            {"name": "使用面积", "desc": area},
            {"name": "朝向", "desc": "朝北"},
            {"name": "户型", "desc": "4室2厅3卫"},
            {"name": "楼层", "desc": "11/14"},
        ],
        "discounts": [
            {
                "tagTxtBgAroundColor": "#ffe8ec",
                "image": _url("discount/coupon.jpg"),
                "txt": "首次签约首月立减300元",
                "tagTxt": "新客立减",
                "tagTxtColor": "#d15a74",
            }
        ],
        "householdItem": [
            {
                "name": "01房间",
                "itemList": [
                    {"icon": _url("item/wardrobe.jpg"), "value": "三门衣柜"},
                    {"icon": _url("item/desk.jpg"), "value": "0.9米书桌"},
                    {"icon": _url("item/ac.jpg"), "value": "空调"},
                ],
            },
            {
                "name": "公共区域",
                "itemList": [
                    {"icon": _url("item/fridge.jpg"), "value": "冰箱"},
                    {"icon": _url("item/washer.jpg"), "value": "洗衣机"},
                    {"icon": _url("item/heater.jpg"), "value": "热水器"},
                ],
            },
        ],
        "support": [
            {"image": _url("support/clean.jpg"), "title": "租期保洁服务", "subTitle": "每月1次公共区域"},
            {"image": _url("support/repair.jpg"), "title": "租期专业维修", "subTitle": "家电维修不额外收费"},
            {"image": _url("support/guard.jpg"), "title": "24小时云管家", "subTitle": "7×24小时在线服务"},
            {"image": _url("support/quality.jpg"), "title": "优质管家", "subTitle": "专属管家贴心服务"},
        ],
        "rentInfo": [
            {"image": _url("roommate/02.jpg"), "title": "02B·巴哥和5个月", "userTag": "女 | 未房聊"},
            {"image": _url("roommate/03.jpg"), "title": "03B·巴哥10个月", "userTag": "男 | 天通苑"},
        ],
        "rentPrice": price,
    }


def _house(
    hid: str,
    title: str,
    address: str,
    area: str,
    area_value: float,
    price: float,
    district: str,
    city: str = "1101",
    province: str = "11",
    payment: str = "月付",
    tags: list[str] | None = None,
    activity: dict | None = None,
    pic_index: int = 0,
) -> dict[str, object]:
    """返回房源字段字典（非 ORM 实例），由 seed_database 构造新实例。"""
    pics = [_url(f"house/list/{pic_index}_1.jpg"), _url(f"house/list/{pic_index}_2.jpg")]
    return dict(
        id=hid,
        housePicture=json.dumps(pics, ensure_ascii=False),
        tags=json.dumps([{"name": t} for t in (tags or ["近地铁", "随时入住"])], ensure_ascii=False),
        houseTitle=title,
        address=address,
        rentArea=area,
        rentPriceUnit="元/月",
        rentPriceListing=f"￥{int(price)}",
        rentPrice=price,
        areaValue=area_value,
        provinceCode=province,
        cityCode=city,
        districtCode=district,
        paymentType=payment,
        activity=json.dumps(activity, ensure_ascii=False) if activity else None,
        detail=json.dumps(
            _detail_payload(hid, area, f"￥{int(price)}"), ensure_ascii=False
        ),
    )


HOUSES: list[dict[str, object]] = [
    _house("H001", "房东直租，巴拉巴拉卡…", "朝阳·喜瑞公寓", "42㎡", 42, 1900, "110105",
           tags=["大开间", "近地铁"], pic_index=0),
    _house("H002", "朝阳·福瑞公寓-主卧独卫带阳台", "朝阳·福瑞公寓", "10.5㎡", 10.5, 3990, "110105",
           payment="年付", tags=["主卧独卫", "随时入住"],
           activity={"title": "新客立减", "textColor": "#d15a74", "textBackGroundColor": "#ffe8ec",
                     "#text": "首月立减300", "icon": _url("icon/gift.jpg")}, pic_index=1),
    _house("H003", "精装一居·拎包入住", "海淀·中关村", "35㎡", 35, 2600, "110108",
           payment="季付", tags=["精装修", "集中供暖"], pic_index=2),
    _house("H004", "两室一厅·南北通透", "朝阳·望京", "78㎡", 78, 5200, "110105",
           tags=["整租", "电梯房"], pic_index=3),
    _house("H005", "温馨次卧·合租好房", "丰台·科技园", "15㎡", 15, 1800, "110105",
           tags=["合租", "押一付一"], pic_index=4),
    _house("H006", "loft复式·挑高设计", "通州·运河", "55㎡", 55, 4300, "110112",
           payment="半年付", tags=["复式", "新小区"], pic_index=5),
    _house("H007", "近地铁精装单间", "昌平·回龙观", "22㎡", 22, 2100, "110105",
           tags=["近地铁", "家电齐全"], pic_index=6),
    _house("H008", "阳光主卧·独立卫浴", "朝阳·国贸", "20㎡", 20, 3200, "110105",
           tags=["主卧独卫", "随时看房"], pic_index=7),
    _house("H009", "简约一居·通勤方便", "大兴·亦庄", "30㎡", 30, 2400, "110105",
           tags=["近地铁", "精装修"], pic_index=8),
    _house("H010", "新小区开间·首月优惠", "朝阳·常营", "40㎡", 40, 1950, "110105",
           tags=["新客立减", "大开间"], pic_index=9),
]


def seed_database(db: Session) -> None:
    """把全部种子数据写入数据库（幂等）。"""
    # 演示用户：手机号 17600000000，供验证码登录直接使用；先建用户以便房源归属。
    demo = db.query(User).filter_by(phone="17600000000").first()
    if demo is None:
        demo = User(phone="17600000000", nickname="谷粒同学", avatar=_url("avatar/default.jpg"))
        db.add(demo)
        db.commit()
        db.refresh(demo)

    for p in PROVINCES:
        if db.get(Province, p["code"]) is None:
            db.add(Province(**p))
    for c in CITIES:
        if db.get(City, c["code"]) is None:
            db.add(City(**c))
    for d in DISTRICTS:
        if db.get(District, d["code"]) is None:
            db.add(District(**d))
    # 演示用户名下的两套房源，供"我的发布"管理演示。
    demo_owned = {"H001", "H002"}
    base_created_at = int(time.time() * 1000) - len(HOUSES) * 3_600_000
    for idx, h in enumerate(HOUSES):
        if db.get(House, h["id"]) is None:
            fields = dict(h)
            fields["ownerId"] = demo.id if h["id"] in demo_owned else None
            fields["status"] = "onsale"
            fields["createdAt"] = base_created_at + idx * 3_600_000
            db.add(House(**fields))
    db.commit()
