"""FastAPI 应用入口。

启动即建表并灌入种子数据（真实 SQLite），注册全部 14 个接口路由。
"""
from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .database import Base, SessionLocal, engine
from .routers import house, pages, region, reservation, user
from .seed import seed_database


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


app = FastAPI(
    title="硅谷租房 API",
    description="依据《租房项目.apifox.json》实现的鸿蒙租房 App 后端（Python + FastAPI）。",
    version="1.0.0",
    lifespan=lifespan,
)

# 鸿蒙模拟器/真机与浏览器跨域访问。
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(pages.router)
app.include_router(region.router)
app.include_router(house.router)
app.include_router(user.router)
app.include_router(reservation.router)


@app.get("/health", tags=["运维"])
def health() -> dict:
    """健康检查。"""
    return {"status": "ok"}
