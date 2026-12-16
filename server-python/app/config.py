"""应用配置：集中管理环境变量，测试与生产共用同一套入口。"""
from __future__ import annotations

import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent


class Settings:
    """从环境变量读取配置；提供合理默认值，开箱即用。"""

    def __init__(self) -> None:
        self.DATABASE_URL: str = os.getenv(
            "ZUFANG_DATABASE_URL", f"sqlite:///{BASE_DIR / 'zufang.db'}"
        )
        # JWT/HMAC 签名密钥。生产环境务必通过环境变量覆盖。
        self.SECRET_KEY: str = os.getenv("ZUFANG_SECRET_KEY", "atguigu-zufang-dev-secret")
        self.TOKEN_TTL_SECONDS: int = int(os.getenv("ZUFANG_TOKEN_TTL", "86400"))
        # 验证码有效期（秒）；开发环境默认 5 分钟。
        self.SMS_CODE_TTL_SECONDS: int = int(os.getenv("ZUFANG_SMS_TTL", "300"))
        # 图片资源根地址：前端 TS 接口中的 imageURL 均为相对路径，拼此前缀返回完整 URL。
        self.ASSET_BASE_URL: str = os.getenv(
            "ZUFANG_ASSET_BASE_URL", "http://localhost:6060/static"
        )


settings = Settings()
