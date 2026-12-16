#!/usr/bin/env python3
"""从《硅谷租房-App交互原型.html》提取内嵌图片，生成后端静态资源目录 static/。

图片来源：
  1. 脚本内 B64 字典（22 张房源实拍 JPEG，ROOM_IMGS 数组为其重复）；
  2. 标记中散落的 <img src="data:image/...">（6 张 banner/图标）。

映射策略（确定性）：
  - 房源类路径（house/list、house/H00X 详情图）← B64 字典按序循环；
  - 其余图标/横幅/头像路径 ← 内联图片按序循环。
路径清单与 app/seed.py、app/data.py 中的 _url/_img 引用一一对应（.jpg 后缀）。

用法：python tools/extract_images.py
"""
from __future__ import annotations

import base64
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HTML_PATH = ROOT.parent / "尚硅谷鸿蒙项目-硅谷租房" / "00_原型" / "硅谷租房-App交互原型.html"
STATIC_DIR = ROOT / "static"


def load_pool() -> tuple[list[bytes], list[bytes]]:
    """返回 (房源图池, 图标图池)。"""
    html = HTML_PATH.read_text(encoding="utf-8")
    m = re.search(r"const\s+B64\s*=\s*(\{.*?\})\s*[;\n]", html, re.S)
    if not m:
        sys.exit("未在原型 HTML 中找到 B64 字典")
    b64 = json.loads(m.group(1))
    rooms = [_decode(v) for k, v in sorted(b64.items())]

    inline_uris = re.findall(r'<img[^>]+src="(data:image/[a-z+]+;base64,[^"]+)"', html)
    icons = [_decode(u) for u in inline_uris]
    if not rooms:
        sys.exit("B64 字典为空")
    if not icons:
        sys.exit("未提取到内联图片")
    return rooms, icons


def _decode(data_uri: str) -> bytes:
    payload = data_uri.split(",", 1)[1]
    return base64.b64decode(payload)


def house_targets() -> list[str]:
    """房源类目标路径（与 seed.py 生成的 URL 一致）。"""
    targets: list[str] = []
    # 列表卡片：house/list/{0..9}_{1,2}.jpg
    for i in range(10):
        targets += [f"house/list/{i}_1.jpg", f"house/list/{i}_2.jpg"]
    # 详情图：house/H001..H010/{main1,main2,living,kitchen}.jpg
    for n in range(1, 11):
        hid = f"H{n:03d}"
        targets += [
            f"house/{hid}/main1.jpg",
            f"house/{hid}/main2.jpg",
            f"house/{hid}/living.jpg",
            f"house/{hid}/kitchen.jpg",
        ]
    return targets


def icon_targets() -> list[str]:
    """图标/横幅/头像类目标路径（与 data.py、seed.py 引用一致）。"""
    return [
        # seed.py
        "avatar/default.jpg",
        "discount/coupon.jpg",
        "icon/gift.jpg",
        *[f"item/{n}.jpg" for n in ("wardrobe", "desk", "ac", "fridge", "washer", "heater")],
        *[f"support/{n}.jpg" for n in ("clean", "repair", "guard", "quality")],
        "roommate/02.jpg",
        "roommate/03.jpg",
        # data.py — home
        "banner/home_banner.jpg",
        "banner/newuser.jpg",
        "banner/whole_rent.jpg",
        *[f"nav/{n}.jpg" for n in ("hezu", "zhuwo", "zhengzu1", "zhengzu23", "xiaoketing", "daketing", "duanzu", "yajin0")],
        "tile/jiafu.jpg",
        "tile/zhineng.jpg",
        *[f"plan/{n}.jpg" for n in ("guli", "jingying", "qiye", "english")],
        "ad/home_ad.jpg",
        # data.py — service
        *[f"service/{n}.jpg" for n in (
            "move", "clean", "new", "appliance", "repair", "move1", "deep", "ac",
            "year", "baby", "cat", "newHome", "window", "washer", "more",
            "activity", "newcomer", "clean2h", "clean3h",
        )],
        # data.py — discover
        *[f"avatar/{n}.jpg" for n in ("a1", "a2", "a3", "a4", "a5", "a6", "a7")],
        *[f"discover/{n}.jpg" for n in ("welfare", "moment", "life", "benefit")],
    ]


def main() -> None:
    rooms, icons = load_pool()
    targets = [(p, rooms) for p in house_targets()] + [(p, icons) for p in icon_targets()]

    if STATIC_DIR.exists():
        for f in STATIC_DIR.rglob("*.jpg"):
            f.unlink()
    written = 0
    for idx, (rel, pool) in enumerate(targets):
        data = pool[idx % len(pool)]
        path = STATIC_DIR / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        written += 1
    print(f"图片池：房源 {len(rooms)} 张 + 图标 {len(icons)} 张")
    print(f"已写出 {written} 个静态文件到 {STATIC_DIR}")


if __name__ == "__main__":
    main()
