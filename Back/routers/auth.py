from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import select
from typing import Optional
from datetime import datetime, timedelta

from db import get_session
from models import User
import auth
from models import Device
import json

router = APIRouter()


@router.post("/api/v1/auth/signup")
def signup(payload: dict, session=Depends(get_session)):
    email = (payload.get("email") or "").strip().lower()
    password = payload.get("password")
    full_name = payload.get("full_name") or payload.get("name")
    car_make = payload.get("car_make")
    car_model = payload.get("car_model")
    car_year = payload.get("car_year")
    license_plate = payload.get("license_plate")
    car_color = payload.get("car_color")
    medical_status = payload.get("medical_status")  # CSV string or None
    emergency_contact = payload.get("emergency_contact")  # JSON string or None
    share_anonymous_location = bool(payload.get("share_anonymous_location"))
    share_anonymous_crash = bool(payload.get("share_anonymous_crash"))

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

    u = User(
        email=email,
        full_name=full_name,
        car_make=car_make,
        car_model=car_model,
        car_year=car_year,
        license_plate=license_plate,
        car_color=car_color,
        medical_status=medical_status,
        emergency_contact=emergency_contact,
        share_anonymous_location=share_anonymous_location,
        share_anonymous_crash=share_anonymous_crash,
        hashed_password=hashed,
        is_admin=is_admin,
        created_at=datetime.utcnow(),
    )
    session.add(u)
    session.commit()
    session.refresh(u)

    # Create a lightweight Device record so this user appears in the Drivers list
    try:
        # use a predictable device_id for user-created drivers
        device_id = f"user-{u.id}"
        vehicle = None
        if car_make or car_model or license_plate:
            vehicle = " ".join([p for p in (car_make, car_model) if p])
            if license_plate:
                vehicle = f"{vehicle} ({license_plate})" if vehicle else f"{license_plate}"

        cfg = {
            "name": u.full_name or u.email,
            "email": u.email,
            "vehicle": vehicle or "",
        }
        d = Device(device_id=device_id, user_id=u.id, config=json.dumps(cfg))
        session.add(d)
        session.commit()
    except Exception:
        # do not block signup on device creation; dashboard will simply not show
        pass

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
