"""应用配置：集中管理环境变量，测试与生产共用同一套入口。

安全基线约定：
- 生产环境（ZUFANG_ENV=production）必须显式提供 ZUFANG_SECRET_KEY，否则启动即失败；
- 生产环境强制关闭验证码演示返回（DEMO_MODE=False），即使 ZUFANG_DEMO_MODE=true 也不生效；
- 生产环境默认不开启跨域，需通过 ZUFANG_CORS_ORIGINS 显式配置白名单；
- 开发/测试环境保留安全默认值，开箱即用。
"""
from __future__ import annotations

import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent

_DEV_SECRET_KEY = "atguigu-zufang-dev-secret"


def _parse_bool(value: str | None, default: bool) -> bool:
    if value is None:
        return default
    return value.strip().lower() in ("1", "true", "yes", "on")


class Settings:
    """从环境变量读取配置；生产环境严格校验，开发环境提供合理默认值。"""

    def __init__(self) -> None:
        self.ENV: str = os.getenv("ZUFANG_ENV", "development").strip().lower()
        self.IS_PRODUCTION: bool = self.ENV == "production"

        self.DATABASE_URL: str = os.getenv(
            "ZUFANG_DATABASE_URL", f"sqlite:///{BASE_DIR / 'zufang.db'}"
        )

        # 签名密钥：生产环境必须显式提供，缺失即启动失败（fail fast）；
        # 开发/测试环境保留固定默认值，便于本地启动与测试复现。
        env_secret = os.getenv("ZUFANG_SECRET_KEY", "").strip()
        if self.IS_PRODUCTION and not env_secret:
            raise RuntimeError(
                "生产环境必须通过环境变量 ZUFANG_SECRET_KEY 提供签名密钥（不可使用默认值）"
            )
        self.SECRET_KEY: str = env_secret or _DEV_SECRET_KEY
        self.TOKEN_TTL_SECONDS: int = int(os.getenv("ZUFANG_TOKEN_TTL", "86400"))

        # 验证码有效期（秒）；开发环境默认 5 分钟。
        self.SMS_CODE_TTL_SECONDS: int = int(os.getenv("ZUFANG_SMS_TTL", "300"))

        # 演示模式：仅开发/测试环境允许验证码接口直接返回验证码（便于教学演示）。
        # 生产环境强制关闭，忽略 ZUFANG_DEMO_MODE 的显式设置。
        self.DEMO_MODE: bool = (
            False if self.IS_PRODUCTION else _parse_bool(os.getenv("ZUFANG_DEMO_MODE"), True)
        )

        # 允许的跨域来源（逗号分隔）。生产环境未配置时为空列表 = 不开启跨域（仅同源）。
        raw_origins = os.getenv("ZUFANG_CORS_ORIGINS", "")
        if raw_origins.strip():
            self.CORS_ORIGINS: list[str] = [
                origin.strip() for origin in raw_origins.split(",") if origin.strip()
            ]
        elif self.IS_PRODUCTION:
            self.CORS_ORIGINS = []
        else:
            self.CORS_ORIGINS = ["*"]

        # 图片资源根地址：前端 TS 接口中的 imageURL 均为相对路径，拼此前缀返回完整 URL。
        self.ASSET_BASE_URL: str = os.getenv(
            "ZUFANG_ASSET_BASE_URL", "http://localhost:6060/static"
        )


settings = Settings()
