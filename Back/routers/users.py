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
    # Parse emergency_contact if it's JSON
    emergency_contact = None
    if current_user.emergency_contact:
        try:
            import json
            emergency_contact = json.loads(current_user.emergency_contact)
        except Exception:
            emergency_contact = current_user.emergency_contact
    
    # Parse medical_status as list
    medical_status = []
    if current_user.medical_status:
        medical_status = [s.strip() for s in current_user.medical_status.split(',') if s.strip()]
    
    return {
        "id": current_user.id,
        "email": current_user.email,
        "full_name": current_user.full_name,
        "car_make": current_user.car_make,
        "car_model": current_user.car_model,
        "car_year": current_user.car_year,
        "license_plate": current_user.license_plate,
        "car_color": current_user.car_color,
        "medical_status": medical_status,
        "emergency_contact": emergency_contact,
        "share_anonymous_location": current_user.share_anonymous_location,
        "share_anonymous_crash": current_user.share_anonymous_crash,
        "is_admin": current_user.is_admin,
    }


@router.put("/api/v1/users/me/profile")
def update_profile(payload: dict, session=Depends(get_session), current_user: User = Depends(auth.get_current_user)):
    import json
    
    # Allowed fields for update
    car_fields = ["car_make", "car_model", "car_year", "license_plate", "car_color"]
    medical_fields = ["medical_status", "emergency_contact"]
    personal_fields = ["full_name"]
    privacy_fields = ["share_anonymous_location", "share_anonymous_crash"]
    allowed = car_fields + medical_fields + personal_fields + privacy_fields
    
    changed = False
    for k in allowed:
        if k not in payload:
            continue
        
        # Special handling for medical_status (convert list to CSV)
        if k == "medical_status":
            medical_list = payload.get("medical_status")
            if isinstance(medical_list, list):
                setattr(current_user, k, ','.join([str(m).strip() for m in medical_list if m]))
            elif isinstance(medical_list, str):
                setattr(current_user, k, medical_list)
            else:
                setattr(current_user, k, None)
            changed = True
            
        # Special handling for emergency_contact (convert dict to JSON)
        elif k == "emergency_contact":
            emergency = payload.get("emergency_contact")
            if isinstance(emergency, dict):
                setattr(current_user, k, json.dumps(emergency))
            elif isinstance(emergency, str):
                setattr(current_user, k, emergency)
            else:
                setattr(current_user, k, None)
            changed = True
            
        # Special handling for car_year (convert to int)
        elif k == "car_year":
            try:
                setattr(current_user, k, int(payload[k]) if payload[k] else None)
                changed = True
            except (ValueError, TypeError):
                pass
        else:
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

