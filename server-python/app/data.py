"""只读展示数据：首页 / 服务页 / 发现页。

字段结构严格对齐前端 TS 接口（IHomeData / IServiceData / IDiscoverData），
图片使用 ASSET_BASE_URL 前缀的相对路径，运行时由路由注入完整 URL。
"""

from __future__ import annotations

from .config import settings

_BASE = settings.ASSET_BASE_URL.rstrip("/")


def _img(path: str) -> str:
    """把相对路径拼成完整图片 URL。"""
    if path.startswith("http://") or path.startswith("https://"):
        return path
    return f"{_BASE}/{path.lstrip('/')}"


def home_info() -> dict:
    """首页信息：banner / 功能导航 / 磁贴 / 计划 / 广告图。"""
    return {
        "bannerList": [
            {"id": 1, "name": "硅谷家装", "imageURL": _img("banner/home_banner.jpg")},
            {"id": 2, "name": "新客立减", "imageURL": _img("banner/newuser.jpg")},
            {"id": 3, "name": "整租特惠", "imageURL": _img("banner/whole_rent.jpg")},
        ],
        "navList": [
            {"id": 1, "title": "合租", "imageURL": _img("nav/hezu.jpg")},
            {"id": 2, "title": "独立主卧", "imageURL": _img("nav/zhuwo.jpg")},
            {"id": 3, "title": "整租1租", "imageURL": _img("nav/zhengzu1.jpg")},
            {"id": 4, "title": "整租2-3租", "imageURL": _img("nav/zhengzu23.jpg")},
            {"id": 5, "title": "小客厅", "imageURL": _img("nav/xiaoketing.jpg")},
            {"id": 6, "title": "大客厅", "imageURL": _img("nav/daketing.jpg")},
            {"id": 7, "title": "短租", "imageURL": _img("nav/duanzu.jpg")},
            {"id": 8, "title": "押金0首付", "imageURL": _img("nav/yajin0.jpg")},
        ],
        "tileList": [
            {"id": 1, "imageURL": _img("tile/jiafu.jpg"), "title": "硅谷家服", "sub_title": "搬家·保洁·清洁·维修"},
            {"id": 2, "imageURL": _img("tile/zhineng.jpg"), "title": "硅谷智能", "sub_title": "全屋智能家装"},
        ],
        "planList": [
            {"id": 1, "imageURL": _img("plan/guli.jpg")},
            {"id": 2, "imageURL": _img("plan/jingying.jpg")},
            {"id": 3, "imageURL": _img("plan/qiye.jpg")},
            {"id": 4, "imageURL": _img("plan/english.jpg")},
        ],
        "adPicture": _img("ad/home_ad.jpg"),
    }


def service_info() -> dict:
    """服务页信息：VIP / 家庭服务 / 活动 / 新人专区 / 保洁服务。"""
    return {
        "vipServiceList": [
            {"name": "余额", "content": 0},
            {"name": "优惠券", "content": 4},
            {"name": "会员特权", "content": 7},
            {"name": "会员福利", "content": 21},
        ],
        "homeServiceList": [
            {"icon": _img("service/move.jpg"), "title": "省心搬家"},
            {"icon": _img("service/clean.jpg"), "title": "日常保洁"},
            {"icon": _img("service/new.jpg"), "title": "新人专区"},
            {"icon": _img("service/appliance.jpg"), "title": "家电清洗"},
            {"icon": _img("service/repair.jpg"), "title": "维修安装"},
            {"icon": _img("service/move1.jpg"), "title": "一站搬家"},
            {"icon": _img("service/deep.jpg"), "title": "深度保洁"},
            {"icon": _img("service/ac.jpg"), "title": "空调清洗"},
            {"icon": _img("service/year.jpg"), "title": "包年初体验"},
            {"icon": _img("service/baby.jpg"), "title": "家庭保姆"},
            {"icon": _img("service/cat.jpg"), "title": "上门喂猫"},
            {"icon": _img("service/newHome.jpg"), "title": "新居开荒"},
            {"icon": _img("service/window.jpg"), "title": "精细擦窗"},
            {"icon": _img("service/washer.jpg"), "title": "洗衣机清洗"},
            {"icon": _img("service/more.jpg"), "title": "更多"},
        ],
        "serviceActivity": {
            "name": "12.9-12.19 限享6大礼包",
            "img": _img("service/activity.jpg"),
            "title": "包年服务好礼享不停",
            "subTitle": "至高领￥300优惠券",
        },
        "newcomerZone": {"img": _img("service/newcomer.jpg")},
        "cleaningServiceInfo": [
            {
                "img": _img("service/clean2h.jpg"),
                "title": "日常保洁2小时",
                "subTitle": "日常保洁2小时内完成",
                "originalPrice": "￥100",
                "priceAfterDiscounts": "￥80",
            },
            {
                "img": _img("service/clean3h.jpg"),
                "title": "日常保洁3小时",
                "subTitle": "日常保洁3小时内完成",
                "originalPrice": "￥160",
                "priceAfterDiscounts": "￥135",
            },
        ],
    }


def discover_info() -> dict:
    """发现页信息：弹幕 / 帖子区 / 福利区。"""
    return {
        "danMuList1": [
            {"avatar": _img("avatar/a1.jpg"), "content": "干饭了"},
            {"avatar": _img("avatar/a2.jpg"), "content": "过生日"},
            {"avatar": _img("avatar/a3.jpg"), "content": "分享你此刻"},
        ],
        "danMuList2": [
            {"avatar": _img("avatar/a4.jpg"), "content": "过生日"},
            {"avatar": _img("avatar/a5.jpg"), "content": "干饭了"},
            {"avatar": _img("avatar/a6.jpg"), "content": "分享你此刻"},
        ],
        "postZone": {
            "mainPost": {
                "followerNum": 4998,
                "title": "出闲置",
                "userAvatar": _img("avatar/a7.jpg"),
                "userName": "打摩的",
                "postContent": "整租一套房子，两室一厅，一厨一卫，95平，南北通透，落地窗，家具家电齐全，拎包入住，希望是女生…",
            },
            "contentBlockList": [
                {"img": _img("discover/welfare.jpg")},
                {"img": _img("discover/moment.jpg")},
                {"img": _img("discover/life.jpg")},
            ],
        },
        "benefits": [
            {"title": "谷粒福利", "img": _img("discover/benefit.jpg")},
            {"title": "谷粒瞬间", "img": _img("discover/moment.jpg")},
            {"title": "谷粒生活馆", "img": _img("discover/life.jpg")},
        ],
    }
