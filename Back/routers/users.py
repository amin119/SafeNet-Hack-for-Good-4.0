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
from fastapi import BackgroundTasks
# from utils.email import send_password_reset_email
import os
import uuid
from datetime import timedelta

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
        "car_make": getattr(current_user, 'car_make', None),
        "car_model": getattr(current_user, 'car_model', None),
        "car_year": getattr(current_user, 'car_year', None),
        "car_color": getattr(current_user, 'car_color', None),
        "license_plate": getattr(current_user, 'license_plate', None),
        "emergency_contact_name": getattr(current_user, 'emergency_contact_name', None),
        "emergency_number": getattr(current_user, 'emergency_number', None),
        "birth_date": (current_user.birth_date.isoformat() if getattr(current_user, 'birth_date', None) is not None else None),
        "medical_diabetes": bool(getattr(current_user, 'medical_diabetes', False)),
        "medical_severe_allergies": bool(getattr(current_user, 'medical_severe_allergies', False)),
        "medical_epilepsy": bool(getattr(current_user, 'medical_epilepsy', False)),
        "medical_other": getattr(current_user, 'medical_other', None),
        "avatar_path": getattr(current_user, 'avatar_path', None),
        "is_admin": current_user.is_admin,
    }


@router.put("/api/v1/users/me/profile")
def update_profile(payload: dict, session=Depends(get_session), current_user: User = Depends(auth.get_current_user)):
    # Allow updating common profile fields including car and medical info
    allowed = [
        "full_name",
        "car_make",
        "car_model",
        "car_year",
        "car_color",
        "license_plate",
        "emergency_contact_name",
        "emergency_number",
        "birth_date",
        "medical_diabetes",
        "medical_severe_allergies",
        "medical_epilepsy",
        "medical_other",
        "avatar_path",
    ]
    changed = False
    for k in allowed:
        if k in payload:
            val = payload[k]
            # special handling for booleans and birth_date
            if k in ["medical_diabetes", "medical_severe_allergies", "medical_epilepsy"]:
                try:
                    setattr(current_user, k, bool(val))
                except Exception:
                    setattr(current_user, k, False)
            elif k == "birth_date":
                # accept ISO date string (with or without Z)
                try:
                    if val is None or val == "":
                        setattr(current_user, 'birth_date', None)
                    else:
                        bd = val
                        if isinstance(bd, str):
                            bd = bd.replace('Z', '+00:00')
                            from datetime import datetime as _dt
                            setattr(current_user, 'birth_date', _dt.fromisoformat(bd))
                        else:
                            setattr(current_user, 'birth_date', bd)
                except Exception:
                    # store raw value as string fallback
                    setattr(current_user, 'birth_date', str(val))
            else:
                setattr(current_user, k, val)
            changed = True
    if changed:
        session.add(current_user)
        session.commit()
        session.refresh(current_user)
    return {"status": "ok", "user": {
        "email": current_user.email,
        "full_name": current_user.full_name,
        "car_make": getattr(current_user, 'car_make', None),
        "car_model": getattr(current_user, 'car_model', None),
        "car_color": getattr(current_user, 'car_color', None),
        "license_plate": getattr(current_user, 'license_plate', None),
        "emergency_contact_name": getattr(current_user, 'emergency_contact_name', None),
        "emergency_number": getattr(current_user, 'emergency_number', None),
        "birth_date": (current_user.birth_date.isoformat() if getattr(current_user, 'birth_date', None) is not None else None),
        "medical_diabetes": bool(getattr(current_user, 'medical_diabetes', False)),
        "medical_severe_allergies": bool(getattr(current_user, 'medical_severe_allergies', False)),
        "medical_epilepsy": bool(getattr(current_user, 'medical_epilepsy', False)),
        "medical_other": getattr(current_user, 'medical_other', None),
        "avatar_path": getattr(current_user, 'avatar_path', None),
    }}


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



@router.post("/api/v1/users/password_reset")
def password_reset_request(payload: dict, background_tasks: BackgroundTasks, session=Depends(get_session)):
    # payload: {"email": "..."}
    email = (payload.get("email") or "").strip().lower()
    if not email:
        raise HTTPException(status_code=400, detail="email required")
    q = select(User).where(User.email == email)
    user = session.exec(q).first()
    if not user:
        # don't reveal user existence
        return {"status": "ok"}

    token = uuid.uuid4().hex
    expires = datetime.utcnow() + timedelta(hours=1)
    pr = PasswordResetToken(user_id=user.id, token=token, expires_at=expires, used=False)
    session.add(pr)
    session.commit()

    # schedule email sending
    reset_url_base = os.getenv("RESET_URL_BASE", "http://localhost:3000/reset-password")
    reset_url = f"{reset_url_base}?token={token}&uid={user.id}"
    # background_tasks.add_task(send_password_reset_email, to_email=user.email, reset_link=reset_url)
    return {"status": "ok"}

