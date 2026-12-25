"""FastAPI 应用入口。

启动即建表并灌入种子数据（真实 SQLite），注册全部接口路由。
错误响应与成功响应使用同一包装结构：{code, message, data, ok}。
"""
from __future__ import annotations

from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles

from .config import settings
from .database import Base, SessionLocal, engine
from .routers import favorite, house, pages, region, reservation, user
from .seed import seed_database

STATIC_DIR = Path(__file__).resolve().parent.parent / "static"


@asynccontextmanager
async def lifespan(app: FastAPI):
    """应用启动：建表 + 种子数据；关闭时释放引擎。"""
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        seed_database(db)
    finally:
        db.close()
    yield
    engine.dispose()


# 生产环境关闭交互式接口文档与 OpenAPI 描述，避免暴露内部接口细节。
app = FastAPI(
    title="硅谷租房 API",
    description="依据《租房项目.apifox.json》实现并增强的鸿蒙租房 App 后端（Python + FastAPI）。",
    version="2.0.0",
    lifespan=lifespan,
    docs_url=None if settings.IS_PRODUCTION else "/docs",
    redoc_url=None if settings.IS_PRODUCTION else "/redoc",
    openapi_url=None if settings.IS_PRODUCTION else "/openapi.json",
)

# 跨域：开发环境默认放行（鸿蒙模拟器/真机与本地浏览器调试）；
# 生产环境默认不开启，需通过 ZUFANG_CORS_ORIGINS 显式配置白名单。
if settings.CORS_ORIGINS:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.CORS_ORIGINS,
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )


def _error(status_code: int, message: str) -> JSONResponse:
    """统一错误响应：与成功包装同构，ok=False。"""
    return JSONResponse(
        status_code=status_code,
        content={"code": status_code, "message": message, "data": None, "ok": False},
    )


@app.exception_handler(HTTPException)
async def http_exception_handler(request: Request, exc: HTTPException) -> JSONResponse:
    """把 HTTPException（401/403/404/400 等）包装为统一结构。"""
    detail = exc.detail if isinstance(exc.detail, str) else "请求失败"
    return _error(exc.status_code, detail)


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request: Request, exc: RequestValidationError) -> JSONResponse:
    """参数校验失败（422）同样走统一包装。"""
    first = exc.errors()[0] if exc.errors() else {}
    loc = ".".join(str(p) for p in first.get("loc", []) if p != "body")
    message = f"参数错误：{loc} {first.get('msg', '格式不正确')}".strip()
    return _error(422, message)


# 静态图片资源：由 tools/extract_images.py 从设计原型提取生成。
if STATIC_DIR.is_dir():
    app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")

app.include_router(pages.router)
app.include_router(region.router)
app.include_router(house.router)
app.include_router(user.router)
app.include_router(reservation.router)
app.include_router(favorite.router)


@app.get("/health", tags=["运维"])
def health() -> dict:
    """健康检查。"""
    return {"status": "ok"}
