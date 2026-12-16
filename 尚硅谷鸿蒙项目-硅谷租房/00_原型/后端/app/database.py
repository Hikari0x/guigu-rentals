"""SQLAlchemy 数据库会话与依赖注入。

采用真实 SQLite 数据库（文件库或内存库），不使用任何 mock。
测试通过环境变量 ZUFANG_DATABASE_URL=sqlite:///:memory: 切换内存库。
"""
from __future__ import annotations

from collections.abc import Generator
from typing import Any

from sqlalchemy import create_engine, event
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker
from sqlalchemy.pool import StaticPool


class Base(DeclarativeBase):
    """所有 ORM 模型的基类。"""

    pass


def _make_engine(url: str):
    connect_args: dict[str, Any] = {}
    pool_kwargs: dict[str, Any] = {}
    if url.startswith("sqlite"):
        # check_same_thread=False 便于 TestClient 跨线程访问。
        connect_args["check_same_thread"] = False
    if url in ("sqlite:///:memory:", "sqlite+pysqlite:///:memory:"):
        # 内存库必须让所有连接共享同一个底层连接，否则建表连接与请求连接各自独立。
        pool_kwargs["poolclass"] = StaticPool
    engine = create_engine(url, connect_args=connect_args, future=True, **pool_kwargs)
    if url.startswith("sqlite"):
        # 开启外键约束（SQLite 默认关闭）。
        @event.listens_for(engine, "connect")
        def _set_sqlite_pragma(dbapi_connection, connection_record):  # type: ignore[no-untyped-def]
            cursor = dbapi_connection.cursor()
            cursor.execute("PRAGMA foreign_keys=ON")
            cursor.close()

    return engine


def build_engine_and_session(url: str):
    """工厂函数：供应用启动和测试显式构建独立引擎。"""
    engine = _make_engine(url)
    session_factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
    return engine, session_factory


# 应用默认引擎（导入配置时确定）。测试中通过 dependency_overrides 覆盖 get_db。
from .config import settings  # noqa: E402

engine, SessionLocal = build_engine_and_session(settings.DATABASE_URL)


def get_db() -> Generator[Session, None, None]:
    """FastAPI 依赖：每请求一个会话，结束后关闭。"""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
