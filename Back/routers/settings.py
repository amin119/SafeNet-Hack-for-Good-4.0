from fastapi import APIRouter, Depends, HTTPException
from db import get_session
from sqlmodel import select, Session
from models import User
import services
import auth

router = APIRouter()


@router.get("/api/v1/settings")
def get_settings(session=Depends(get_session)):
    """Return current application settings."""
    return services.get_settings(session)


@router.put("/api/v1/settings")
def put_settings(payload: dict, session=Depends(get_session)):
    """Update application settings. Accepts a JSON payload with the keys used by the frontend."""
    res = services.update_settings(session, payload)
    return res


@router.get("/api/v1/user/profile")
def get_user_profile(current_user: User = Depends(auth.get_current_user), session: Session = Depends(get_session)):
    """Get current user's profile including medical and emergency info."""
    q = select(User).where(User.id == current_user.id)
    user = session.exec(q).first()
    
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    # Parse emergency_contact if it's JSON
    emergency_contact = None
    if user.emergency_contact:
        try:
            import json
            emergency_contact = json.loads(user.emergency_contact)
        except Exception:
            emergency_contact = user.emergency_contact
    
    # Parse medical_status as list
    medical_status = []
    if user.medical_status:
        medical_status = [s.strip() for s in user.medical_status.split(',') if s.strip()]
    
    return {
        "id": user.id,
        "email": user.email,
        "full_name": user.full_name,
        "car_make": user.car_make,
        "car_model": user.car_model,
        "car_year": user.car_year,
        "license_plate": user.license_plate,
        "car_color": user.car_color,
        "medical_status": medical_status,
        "emergency_contact": emergency_contact,
        "share_anonymous_location": user.share_anonymous_location,
        "share_anonymous_crash": user.share_anonymous_crash,
    }


@router.put("/api/v1/user/profile")
def update_user_profile(
    payload: dict,
    current_user: User = Depends(auth.get_current_user),
    session: Session = Depends(get_session)
):
    """Update current user's profile including medical and emergency info.
    
    Payload example:
    {
        "full_name": "John Doe",
        "car_make": "Toyota",
        "car_model": "Camry",
        "car_year": 2022,
        "license_plate": "ABC123",
        "car_color": "Blue",
        "medical_status": ["diabetes", "high tension"],  # Array of conditions
        "emergency_contact": {"name": "Jane Doe", "phone": "123-456-7890", "relation": "spouse"},
        "share_anonymous_location": true,
        "share_anonymous_crash": false
    }
    """
    import json
    
    q = select(User).where(User.id == current_user.id)
    user = session.exec(q).first()
    
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    # Update basic info
    if 'full_name' in payload:
        user.full_name = payload.get('full_name')
    
    # Update car info
    if 'car_make' in payload:
        user.car_make = payload.get('car_make')
    if 'car_model' in payload:
        user.car_model = payload.get('car_model')
    if 'car_year' in payload:
        try:
            user.car_year = int(payload.get('car_year')) if payload.get('car_year') else None
        except Exception:
            pass
    if 'license_plate' in payload:
        user.license_plate = payload.get('license_plate')
    if 'car_color' in payload:
        user.car_color = payload.get('car_color')
    
    # Update medical status (convert list to CSV string)
    if 'medical_status' in payload:
        medical_list = payload.get('medical_status')
        if isinstance(medical_list, list):
            user.medical_status = ','.join([str(m).strip() for m in medical_list if m])
        elif isinstance(medical_list, str):
            user.medical_status = medical_list
        else:
            user.medical_status = None
    
    # Update emergency contact (convert dict to JSON string)
    if 'emergency_contact' in payload:
        emergency = payload.get('emergency_contact')
        if isinstance(emergency, dict):
            user.emergency_contact = json.dumps(emergency)
        elif isinstance(emergency, str):
            user.emergency_contact = emergency
        else:
            user.emergency_contact = None
    
    # Update sharing settings
    if 'share_anonymous_location' in payload:
        user.share_anonymous_location = bool(payload.get('share_anonymous_location'))
    if 'share_anonymous_crash' in payload:
        user.share_anonymous_crash = bool(payload.get('share_anonymous_crash'))
    
    session.add(user)
    session.commit()
    session.refresh(user)
    
    # Return updated profile
    emergency_contact = None
    if user.emergency_contact:
        try:
            emergency_contact = json.loads(user.emergency_contact)
        except Exception:
            emergency_contact = user.emergency_contact
    
    medical_status = []
    if user.medical_status:
        medical_status = [s.strip() for s in user.medical_status.split(',') if s.strip()]
    
    return {
        "id": user.id,
        "email": user.email,
        "full_name": user.full_name,
        "car_make": user.car_make,
        "car_model": user.car_model,
        "car_year": user.car_year,
        "license_plate": user.license_plate,
        "car_color": user.car_color,
        "medical_status": medical_status,
        "emergency_contact": emergency_contact,
        "share_anonymous_location": user.share_anonymous_location,
        "share_anonymous_crash": user.share_anonymous_crash,
    }
