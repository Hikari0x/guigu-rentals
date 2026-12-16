"""Token 鉴权：基于标准库 hmac + base64url 的紧凑签名令牌。

格式（与 JWT 三段式兼容思路，但不依赖第三方库）：
    base64url(payload).base64url(signature)
payload 为 JSON：{"uid": <用户id>, "exp": <Unix秒>}
签名 = HMAC-SHA256(secret, base64url(payload))
"""
from __future__ import annotations

import base64
import hashlib
import hmac
import json
import time
from typing import Any

from fastapi import Depends, Header, HTTPException, status

from .config import settings


def _b64url_encode(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


def _b64url_decode(text: str) -> bytes:
    padding = "=" * (-len(text) % 4)
    return base64.urlsafe_b64decode(text + padding)


def create_token(user_id: int) -> str:
    """为用户签发令牌，有效期取自配置。"""
    payload: dict[str, Any] = {
        "uid": user_id,
        "exp": int(time.time()) + settings.TOKEN_TTL_SECONDS,
    }
    body = _b64url_encode(
        json.dumps(payload, separators=(",", ":"), sort_keys=True).encode("utf-8")
    )
    signature = _b64url_encode(
        hmac.new(settings.SECRET_KEY.encode("utf-8"), body.encode("ascii"), hashlib.sha256).digest()
    )
    return f"{body}.{signature}"


def decode_token(token: str) -> dict[str, Any]:
    """校验签名与有效期，返回 payload；失败抛 401。"""
    try:
        body, signature = token.split(".", 1)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="token 格式错误") from exc

    expected = _b64url_encode(
        hmac.new(settings.SECRET_KEY.encode("utf-8"), body.encode("ascii"), hashlib.sha256).digest()
    )
    if not hmac.compare_digest(signature, expected):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="token 签名无效")

    try:
        payload = json.loads(_b64url_decode(body))
    except (ValueError, UnicodeDecodeError) as exc:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="token 内容非法") from exc

    if payload.get("exp", 0) < int(time.time()):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="token 已过期")
    return payload


def get_current_user_id(token: str | None = Header(default=None, alias="token")) -> int:
    """依赖：从 header 的 token 解析当前用户 id。"""
    if not token:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="缺少 token")
    payload = decode_token(token)
    return int(payload["uid"])
