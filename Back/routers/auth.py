from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import select
from typing import Optional
from datetime import datetime, timedelta

from db import get_session
from models import User
import auth

router = APIRouter()


@router.post("/api/v1/auth/signup")
def signup(payload: dict, session=Depends(get_session)):
    email = (payload.get("email") or "").strip().lower()
    password = payload.get("password")
    full_name = payload.get("full_name") or payload.get("name")

    if not email or not password:
        raise HTTPException(status_code=400, detail="email and password required")

    # check existing
    q = select(User).where(User.email == email)
    existing = session.exec(q).first()
    if existing:
        raise HTTPException(status_code=400, detail="user already exists")

    hashed = auth.get_password_hash(password)

    # if no users exist yet, make first one admin
    any_q = select(User)
    any_user = session.exec(any_q).first()
    is_admin = False if any_user else True

    u = User(email=email, full_name=full_name, hashed_password=hashed, is_admin=is_admin, created_at=datetime.utcnow())
    session.add(u)
    session.commit()
    session.refresh(u)

    return {"email": u.email, "full_name": u.full_name, "is_admin": u.is_admin}


@router.post("/api/v1/auth/login")
def login(payload: dict, session=Depends(get_session)):
    email = (payload.get("email") or "").strip().lower()
    password = payload.get("password")
    if not email or not password:
        raise HTTPException(status_code=400, detail="email and password required")

    q = select(User).where(User.email == email)
    user = session.exec(q).first()
    if not user or not user.hashed_password:
        raise HTTPException(status_code=401, detail="invalid credentials")

    if not auth.verify_password(password, user.hashed_password):
        raise HTTPException(status_code=401, detail="invalid credentials")

    access_token = auth.create_access_token({"sub": user.email, "is_admin": user.is_admin})
    return {"access_token": access_token, "token_type": "bearer", "user": {"email": user.email, "full_name": user.full_name, "is_admin": user.is_admin}}
