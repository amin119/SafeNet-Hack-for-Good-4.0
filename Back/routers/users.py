from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import select
from datetime import datetime, timedelta
import uuid

from db import get_session
from models import User, PasswordResetToken, PrivacySettings, AlertCustomization
import auth
from schemas import (
    UserCreate,
    UserLogin,
    Token,
    PrivacySettingsIn,
    AlertCustomizationIn,
)

router = APIRouter()


@router.post("/api/v1/users/signup", response_model=Token)
def signup(payload: UserCreate, session=Depends(get_session)):
    email = payload.email.strip().lower()
    if payload.password != payload.confirm_password:
        raise HTTPException(status_code=400, detail="passwords do not match")

    q = select(User).where(User.email == email)
    existing = session.exec(q).first()
    if existing:
        raise HTTPException(status_code=409, detail="user already exists")

    hashed = auth.get_password_hash(payload.password)
    u = User(email=email, full_name=(payload.first_name or "") + (" " + (payload.last_name or "") if payload.last_name else ""), hashed_password=hashed, is_admin=False, created_at=datetime.utcnow())
    session.add(u)
    session.commit()
    session.refresh(u)

    # create default privacy and alert records
    ps = PrivacySettings(user_id=u.id, share_location=False, share_crash=False, created_at=datetime.utcnow())
    ac = AlertCustomization(user_id=u.id, alerts_enabled=True, high_risk_threshold=80, created_at=datetime.utcnow())
    session.add(ps)
    session.add(ac)
    session.commit()

    token = auth.create_access_token({"sub": u.email, "is_admin": u.is_admin})
    return {"access_token": token, "token_type": "bearer"}


@router.post("/api/v1/users/login", response_model=Token)
def login(payload: UserLogin, session=Depends(get_session)):
    email = payload.email.strip().lower()
    q = select(User).where(User.email == email)
    user = session.exec(q).first()
    if not user or not user.hashed_password:
        raise HTTPException(status_code=401, detail="invalid credentials")
    if not auth.verify_password(payload.password, user.hashed_password):
        raise HTTPException(status_code=401, detail="invalid credentials")
    access_token = auth.create_access_token({"sub": user.email, "is_admin": user.is_admin})
    return {"access_token": access_token, "token_type": "bearer"}


@router.get("/api/v1/users/me")
def get_me(current_user: User = Depends(auth.get_current_user)):
    return {
        "id": current_user.id,
        "email": current_user.email,
        "full_name": current_user.full_name,
        "car_mark": current_user.car_mark,
        "car_model": current_user.car_model,
        "license_plate": current_user.license_plate,
        "is_admin": current_user.is_admin,
    }


@router.put("/api/v1/users/me/profile")
def update_profile(payload: dict, session=Depends(get_session), current_user: User = Depends(auth.get_current_user)):
    allowed = ["first_name", "last_name", "age_range", "driving_experience"]
    changed = False
    for k in allowed:
        if k in payload:
            setattr(current_user, k, payload[k])
            changed = True
    if changed:
        session.add(current_user)
        session.commit()
        session.refresh(current_user)
    return {"status": "ok", "user": {"email": current_user.email, "full_name": current_user.full_name}}


@router.get("/api/v1/users/me/privacy_settings")
def get_privacy(session=Depends(get_session), current_user: User = Depends(auth.get_current_user)):
    q = select(PrivacySettings).where(PrivacySettings.user_id == current_user.id)
    ps = session.exec(q).first()
    if not ps:
        raise HTTPException(status_code=404, detail="privacy settings not found")
    return {"share_driving_risk_data": ps.share_location, "share_anonymous_crash_data": ps.share_crash}


@router.put("/api/v1/users/me/privacy_settings")
def update_privacy(payload: PrivacySettingsIn, session=Depends(get_session), current_user: User = Depends(auth.get_current_user)):
    q = select(PrivacySettings).where(PrivacySettings.user_id == current_user.id)
    ps = session.exec(q).first()
    if not ps:
        ps = PrivacySettings(user_id=current_user.id, created_at=datetime.utcnow())
    ps.share_location = bool(payload.share_driving_risk_data)
    ps.share_crash = bool(payload.share_anonymous_crash_data)
    session.add(ps)
    session.commit()
    return {"status": "ok", "privacy_settings": {"share_driving_risk_data": ps.share_location, "share_anonymous_crash_data": ps.share_crash}}


@router.get("/api/v1/users/me/alert_customization")
def get_alert_customization(session=Depends(get_session), current_user: User = Depends(auth.get_current_user)):
    q = select(AlertCustomization).where(AlertCustomization.user_id == current_user.id)
    ac = session.exec(q).first()
    if not ac:
        raise HTTPException(status_code=404, detail="alert customization not found")
    return {
        "drowsy_driver_enabled": ac.high_risk_threshold is not None,
        "alerts_enabled": ac.alerts_enabled,
        "alert_volume": ac.high_risk_threshold,
    }


@router.put("/api/v1/users/me/alert_customization")
def update_alert_customization(payload: AlertCustomizationIn, session=Depends(get_session), current_user: User = Depends(auth.get_current_user)):
    q = select(AlertCustomization).where(AlertCustomization.user_id == current_user.id)
    ac = session.exec(q).first()
    if not ac:
        ac = AlertCustomization(user_id=current_user.id, created_at=datetime.utcnow())
    # map fields defensively
    if payload.alert_volume is not None:
        ac.high_risk_threshold = int(payload.alert_volume)
    ac.alerts_enabled = True if payload.drowsy_driver_enabled else ac.alerts_enabled
    session.add(ac)
    session.commit()
    return {"status": "ok"}

