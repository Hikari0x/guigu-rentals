"""用户接口测试：验证码、登录、token 鉴权、用户信息。"""
import hashlib
import hmac
import json
import time
from typing import Any

import pytest
from fastapi import HTTPException
from sqlalchemy.orm import sessionmaker

from app.auth import _b64url_encode, create_token, decode_token
from app.config import settings
from app.models import SmsCode
from .conftest import TestClient, login_headers


def test_send_sms_code(client: TestClient) -> None:
    resp = client.post("/sendSMSCode", json={"phone": "13700000000"})
    assert resp.status_code == 200
    code = resp.json()["data"]
    assert isinstance(code, str) and len(code) == 6 and code.isdigit()


@pytest.mark.parametrize("phone", ["13600000001", "13600000002", "13600000003"])
def test_login_creates_user_and_token(client: TestClient, phone: str) -> None:
    code = client.post("/sendSMSCode", json={"phone": phone}).json()["data"]
    resp = client.post("/login", json={"phone": phone, "code": code})
    assert resp.status_code == 200
    token = resp.json()["data"]["token"]
    assert isinstance(token, str)

    info = client.get("/auth/user/userInfo", headers={"token": token})
    assert info.status_code == 200
    assert set(info.json()["data"]) == {"id", "nickname", "avatar"}


def test_login_wrong_code(client: TestClient, db_factory: sessionmaker) -> None:
    """把库里的验证码改为确定值，再用错误码登录应失败。"""
    phone = "13500000000"
    client.post("/sendSMSCode", json={"phone": phone})
    db = db_factory()
    try:
        record = db.get(SmsCode, phone)
        assert record is not None
        record.code = "111111"
        db.commit()
    finally:
        db.close()
    resp = client.post("/login", json={"phone": phone, "code": "000000"})
    assert resp.status_code == 400
    assert "验证码错误" in resp.json()["message"]


def test_login_expired_code(client: TestClient, db_factory: sessionmaker) -> None:
    """把验证码有效期改为过去时间，登录应失败。"""
    phone = "13400000000"
    client.post("/sendSMSCode", json={"phone": phone})
    db = db_factory()
    try:
        record = db.get(SmsCode, phone)
        assert record is not None
        record.expiresAt = int(time.time()) - 1
        db.commit()
    finally:
        db.close()
    resp = client.post("/login", json={"phone": phone, "code": "123456"})
    assert resp.status_code == 400
    assert "过期" in resp.json()["message"]


def test_code_replay_rejected(client: TestClient) -> None:
    """验证码用后即焚，重复使用应失败。"""
    phone = "13300000000"
    code = client.post("/sendSMSCode", json={"phone": phone}).json()["data"]
    assert client.post("/login", json={"phone": phone, "code": code}).status_code == 200
    assert client.post("/login", json={"phone": phone, "code": code}).status_code == 400


def test_login_missing_code(client: TestClient) -> None:
    """未发送验证码直接登录应失败。"""
    resp = client.post("/login", json={"phone": "13200000000", "code": "123456"})
    assert resp.status_code == 400


@pytest.mark.parametrize(
    "headers,expected_status",
    [
        ({}, 401),
        ({"token": "invalid.token"}, 401),
        ({"token": "abc"}, 401),
    ],
)
def test_user_info_requires_valid_token(client: TestClient, headers: dict, expected_status: int) -> None:
    assert client.get("/auth/user/userInfo", headers=headers).status_code == expected_status


def test_token_expired_declined() -> None:
    """构造已过期 token（标准库签名），decode 应抛 401。"""
    payload = _b64url_encode(
        json.dumps({"uid": 1, "exp": int(time.time()) - 10}, sort_keys=True).encode()
    )
    sig = _b64url_encode(
        hmac.new(settings.SECRET_KEY.encode(), payload.encode(), hashlib.sha256).digest()
    )
    with pytest.raises(HTTPException) as exc:
        decode_token(f"{payload}.{sig}")
    assert exc.value.status_code == 401


def test_token_tampered_declined() -> None:
    token = create_token(7)
    body, _ = token.split(".", 1)
    with pytest.raises(HTTPException) as exc:
        decode_token(f"{body}.tampered_signature")
    assert exc.value.status_code == 401


def test_token_roundtrip() -> None:
    token = create_token(42)
    payload: dict[str, Any] = decode_token(token)
    assert payload["uid"] == 42
    assert payload["exp"] > int(time.time())


def test_demo_user_info(client: TestClient) -> None:
    """种子演示用户 17600000000 可正常登录并查询资料。"""
    headers = login_headers(client, "17600000000")
    info = client.get("/auth/user/userInfo", headers=headers)
    assert info.status_code == 200
    assert info.json()["data"]["nickname"] == "谷粒同学"


def test_update_user_profile(client: TestClient) -> None:
    """更新昵称与头像后，查询接口返回新资料。"""
    headers = login_headers(client)
    resp = client.put(
        "/auth/user/userInfo",
        headers=headers,
        json={"nickname": "租房达人", "avatar": "http://localhost:6060/static/avatar/a1.jpg"},
    )
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert data["nickname"] == "租房达人"
    assert data["avatar"].endswith("avatar/a1.jpg")

    info = client.get("/auth/user/userInfo", headers=headers).json()["data"]
    assert info["nickname"] == "租房达人"


def test_update_user_profile_requires_token_and_valid(client: TestClient) -> None:
    assert client.put("/auth/user/userInfo", json={"nickname": "x"}).status_code == 401
    headers = login_headers(client)
    # 昵称缺失 -> 422 统一错误包装
    resp = client.put("/auth/user/userInfo", headers=headers, json={"avatar": "x"})
    assert resp.status_code == 422
    assert resp.json()["ok"] is False
