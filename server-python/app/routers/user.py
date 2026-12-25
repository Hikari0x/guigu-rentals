"""用户接口：/sendSMSCode、/login、/auth/user/userInfo。

验证码为真实生成并入库（带过期时间）；登录校验验证码后签发 token；
userInfo 从 token 解析用户 id 并查真实用户表。全程无 mock。
"""
from __future__ import annotations

import random
import time

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from ..auth import create_token, get_current_user_id
from ..config import settings
from ..database import get_db
from ..models import SmsCode, User
from ..schemas import LoginRequest, SmsCodeRequest, UserProfileRequest, ok

router = APIRouter(tags=["用户"])


@router.post("/sendSMSCode")
def send_sms_code(payload: SmsCodeRequest, db: Session = Depends(get_db)) -> dict:
    """发送验证码：生成 6 位码入库（带过期时间）。

    仅演示模式（开发/测试环境）直接返回验证码便于走通登录；
    生产环境（ZUFANG_ENV=production）强制关闭演示返回，接入真实短信服务后由短信下发。
    """
    code = f"{random.randint(0, 999999):06d}"
    expires = int(time.time()) + settings.SMS_CODE_TTL_SECONDS
    record = db.get(SmsCode, payload.phone)
    if record is None:
        db.add(SmsCode(phone=payload.phone, code=code, expiresAt=expires))
    else:
        record.code = code
        record.expiresAt = expires
    db.commit()
    if settings.DEMO_MODE:
        # 教学演示环境返回验证码，便于前端自动填入并走通登录流程。
        return ok(code)
    # 生产环境禁止返回验证码，避免任意手机号被直接登录。
    return ok({"sent": True})


@router.post("/login")
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> dict:
    """登录：校验验证码（未过期且匹配），签发 token。"""
    record = db.get(SmsCode, payload.phone)
    if record is None or record.expiresAt < int(time.time()):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="验证码已过期，请重新获取")
    if record.code != payload.code:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="验证码错误")

    user = db.query(User).filter_by(phone=payload.phone).first()
    if user is None:
        user = User(phone=payload.phone, nickname=f"谷粒_{payload.phone[-4:]}", avatar="")
        db.add(user)
        db.commit()
        db.refresh(user)

    # 校验成功后作废旧验证码，防止重放。
    db.delete(record)
    db.commit()
    return ok({"token": create_token(user.id)})


@router.get("/auth/user/userInfo")
def user_info(
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """查询用户信息（需 token）：返回 IUserInfo。"""
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="用户不存在")
    return ok({"id": user.id, "nickname": user.nickname, "avatar": user.avatar})


@router.put("/auth/user/userInfo")
def update_user_info(
    payload: UserProfileRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db),
) -> dict:
    """更新用户资料（需 token）：昵称与头像。"""
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="用户不存在")
    user.nickname = payload.nickname
    user.avatar = payload.avatar
    db.commit()
    return ok({"id": user.id, "nickname": user.nickname, "avatar": user.avatar})
