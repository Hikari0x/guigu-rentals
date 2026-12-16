"""测试夹具：为每个测试构建全新的真实内存 SQLite 库（不使用任何 mock）。

- 通过 dependency_overrides 把 get_db 换成测试会话工厂；
- 库表由 SQLAlchemy 真实创建，种子数据由 seed_database 真实写入；
- 不进入 TestClient 的 lifespan（避免全局 engine 干扰），建表与种子在本夹具内完成。
- db_factory 夹具与 client 共享同一个会话工厂，便于测试直接操作真实库造数据。
"""
from __future__ import annotations

from collections.abc import Generator
from typing import Any

import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import sessionmaker

from app.database import Base, build_engine_and_session, get_db
from app.main import app
from app.seed import seed_database


@pytest.fixture()
def db_factory() -> Generator[sessionmaker, None, None]:
    """每个测试独立、已建表并灌入种子的会话工厂。"""
    engine, session_factory = build_engine_and_session("sqlite:///:memory:")
    Base.metadata.create_all(bind=engine)
    db = session_factory()
    try:
        seed_database(db)
    finally:
        db.close()
    try:
        yield session_factory
    finally:
        engine.dispose()


@pytest.fixture()
def client(db_factory: sessionmaker) -> Generator[TestClient, None, None]:
    """HTTP 客户端，其 get_db 依赖指向 db_factory 的真实内存库。"""

    def _override_get_db() -> Generator[Any, None, None]:
        session = db_factory()
        try:
            yield session
        finally:
            session.close()

    app.dependency_overrides[get_db] = _override_get_db
    test_client = TestClient(app)
    try:
        yield test_client
    finally:
        app.dependency_overrides.clear()


def login_headers(client: TestClient, phone: str = "13900000001") -> dict[str, str]:
    """真实走一遍验证码登录，返回带 token 的请求头。"""
    sms = client.post("/sendSMSCode", json={"phone": phone})
    assert sms.status_code == 200
    code = sms.json()["data"]
    resp = client.post("/login", json={"phone": phone, "code": code})
    assert resp.status_code == 200
    return {"token": resp.json()["data"]["token"]}
