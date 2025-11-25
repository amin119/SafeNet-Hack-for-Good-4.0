from fastapi import APIRouter, HTTPException, UploadFile, File, Form, BackgroundTasks, Query, Depends, Body, Request
from datetime import datetime
import uuid
import json
import time
from sqlmodel import Session, select
from db import engine, get_session
from models import Event, Incident, Device, User
from storage import save_thumbnail
from utils import geohash

router = APIRouter()

# Will be set by main.py
mqtt_client = None


@router.post("/api/v1/snapshots")
async def upload_snapshot(device_id: str = Form(...), timestamp: str = Form(...), file: UploadFile = File(...)):
    """Upload a snapshot from a device"""
    filename = f"{device_id}_{int(datetime.utcnow().timestamp())}_{uuid.uuid4().hex[:8]}_{file.filename}"
    relpath, size = await save_thumbnail(file, filename)
    return {"path": relpath, "size": size}


@router.post("/api/v1/events")
async def post_event(background_tasks: BackgroundTasks, request: Request, event: dict = Body(...)):
    """Post a driving event with geohash calculation and car info enrichment.
    
    Input format:
    {
        "category": "driver" or "environment",
        "sub_category": "drowsiness", "emotions", etc.,
        "device_id": "device_uuid",
        "latitude": 48.8566,
        "longitude": 2.3522
    }
    
    Process:
    1. Validate input
    2. Fetch device and linked user (car details)
    3. Calculate geohash from coordinates
    4. Save event with geohash
    5. Return event data with car details (for publishing to /events/:geohash)
    """
    # Read raw payload (log for debugging) and support payloads wrapped inside a `payload` key.
    try:
        raw = await request.json()
    except Exception:
        raw = event

    # If the client wrapped the payload (some clients do), extract it
    if isinstance(raw, dict) and 'payload' in raw and isinstance(raw['payload'], dict):
        payload_dict = raw['payload']
    elif isinstance(event, dict):
        payload_dict = event
    else:
        payload_dict = raw

    print(f"[EVENTS] Received payload: {payload_dict}")

    category = payload_dict.get("category")
    sub_category = payload_dict.get("sub_category")
    device_id = payload_dict.get("device_id")
    latitude = payload_dict.get("latitude")
    longitude = payload_dict.get("longitude")
    
    # Validate required fields
    if not all([category, sub_category, device_id, latitude is not None, longitude is not None]):
        raise HTTPException(
            status_code=400,
            detail="category, sub_category, device_id, latitude, and longitude are required"
        )
    
    # Validate category
    valid_categories = ["driver", "environment"]
    if category not in valid_categories:
        raise HTTPException(status_code=400, detail=f"category must be one of {valid_categories}")
    
    # Validate sub_category
    valid_subcategories = {
        "driver": ["drowsiness", "emotions", "distraction", "driving"],
        "environment": ["accident", "vehicles"]
    }
    if sub_category not in valid_subcategories.get(category, []):
        raise HTTPException(
            status_code=400,
            detail=f"sub_category must be one of {valid_subcategories[category]} for category '{category}'"
        )
    
    # Validate coordinates
    if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
        raise HTTPException(status_code=400, detail="Invalid coordinates")
    
    ts_raw = payload_dict.get("timestamp")
    try:
        ts = datetime.fromisoformat(ts_raw.replace("Z", "+00:00")) if ts_raw else datetime.utcnow()
    except Exception:
        ts = datetime.utcnow()
    
    # Calculate geohash
    gh = geohash(latitude, longitude, precision=6)
    
    # Fetch device and car details
    car_make = None
    car_model = None
    car_color = None
    user = None
    driver_id = device_id  # Default to device_id
    
    with Session(engine) as session:
        # Get device
        device_q = select(Device).where(Device.device_id == device_id)
        device = session.exec(device_q).first()
        
        if device and device.user_id:
            # Get user (car details)
            user_q = select(User).where(User.id == device.user_id)
            user = session.exec(user_q).first()
            
            if user:
                car_make = user.car_make
                car_model = user.car_model
                car_color = user.car_color
                driver_id = f"{device.user_id}"  # Use user_id as driver_id
        
        # Store event
        to_send={
            "category": category,
            "sub_category": sub_category,
            "device_id": device_id,
            "latitude": latitude,
            "longitude": longitude,
            "geohash": gh,
            "timestamp": ts.isoformat(),
            "car_make": car_make,
            "car_model": car_model,
            "car_color": car_color,
            # Medical info
            "emergency_contact_name": user.emergency_contact_name if user else None,
            "emergency_number": user.emergency_number if user else None,
            "medical_diabetes": user.medical_diabetes if user else False,
            "medical_severe_allergies": user.medical_severe_allergies if user else False,
            "medical_epilepsy": user.medical_epilepsy if user else False,
            "medical_other": user.medical_other if user else None,
            "birth_date": user.birth_date.isoformat() if user and user.birth_date else None
        }
        
        ev = Event(
            event_id=str(uuid.uuid4()),
            device_id=device_id,
            driver_id=driver_id,
            category=category,
            sub_category=sub_category,
            latitude=latitude,
            longitude=longitude,
            geohash=gh,
            timestamp=ts,
            payload=json.dumps(payload_dict)
        )
        session.add(ev)
        try:
            session.commit()
        except Exception as db_e:
            # log detailed info for debugging and rollback
            print(f"[EVENTS][ERROR] DB commit failed: {db_e}; payload: {payload_dict}")
            session.rollback()
            raise HTTPException(status_code=500, detail="Database error while storing event")
        session.refresh(ev)
        # capture values we need after the session closes to avoid DetachedInstanceError
        saved_event_id = ev.event_id
        # If this event is an accident, persist it as an Incident as well
        if sub_category == 'accident':
            try:
                inc = Incident(
                    device_id=device_id,
                    driver_id=driver_id,
                    category=category,
                    sub_category=sub_category,
                    latitude=latitude,
                    longitude=longitude,
                    geohash=gh,
                    timestamp=ts,
                    score=100.0,
                    severity='high',
                    payload=json.dumps(event)
                )
                session.add(inc)
                session.commit()
                session.refresh(inc)
                # expose created incident id in the response payload (optional)
                to_send['incident_id'] = inc.id
            except Exception as e:
                print(f"[INCIDENT] Failed to create incident: {e}")
    
    # Publish to MQTT if client is connected
    if mqtt_client:
        target_topic = f"/events/{gh}"
        payload_str = json.dumps(to_send, indent=2)
        
        try:
            result = mqtt_client.publish(target_topic, payload_str, qos=1)
            print(f"[MQTT] Published to {target_topic}: {result.rc}")
        except Exception as e:
            print(f"[MQTT ERROR] Failed to publish: {e}")
    
    # Return event data with car details (for publishing to broker)
    return {
        "event_id": saved_event_id,
        "status": "stored",
        "geohash": gh,
        "topic": f"/events/{gh}",
        # Data to publish to broker
        "publish_data": {
            "category": category,
            "sub_category": sub_category,
            "latitude": latitude,
            "longitude": longitude,
            "car_make": to_send["car_make"],
            "car_model": to_send["car_model"],
            "car_color": to_send["car_color"],
            "emergency_contact_name": to_send["emergency_contact_name"],
            "emergency_number": to_send["emergency_number"],
            "medical_diabetes": to_send["medical_diabetes"],
            "medical_severe_allergies": to_send["medical_severe_allergies"],
            "medical_epilepsy": to_send["medical_epilepsy"],
            "medical_other": to_send["medical_other"],
            "birth_date": to_send["birth_date"]
        },
        # Data saved to database
        "saved_data": {
            "event_id": saved_event_id,
            "category": category,
            "sub_category": sub_category,
            "latitude": latitude,
            "longitude": longitude,
            "geohash": gh,
            "timestamp": ts.isoformat()
        }
    }


@router.get("/api/v1/incidents")
def list_incidents(from_ts: str = Query(None), to_ts: str = Query(None), severity: str = Query(None), 
                   category: str = Query(None), driver_id: str = Query(None), device_id: str = Query(None),
                   geohash: str = Query(None)):
    """List incidents with optional filtering
    
    Query parameters:
    - from_ts: ISO timestamp (e.g., 2025-11-21T00:00:00Z)
    - to_ts: ISO timestamp
    - severity: "low", "moderate", "high"
    - category: "driver" or "environment"
    - driver_id: Filter by driver/device identifier
    - device_id: Filter by specific device
    - geohash: Filter by geohash (location-based)
    """
    with Session(engine) as session:
        q = select(Incident)
        
        if from_ts:
            try:
                fdt = datetime.fromisoformat(from_ts.replace("Z", "+00:00"))
                q = q.where(Incident.timestamp >= fdt)
            except Exception:
                pass
        
        if to_ts:
            try:
                tdt = datetime.fromisoformat(to_ts.replace("Z", "+00:00"))
                q = q.where(Incident.timestamp <= tdt)
            except Exception:
                pass
        
        if severity:
            q = q.where(Incident.severity == severity)
        
        if category:
            q = q.where(Incident.category == category)
        
        if driver_id:
            q = q.where(Incident.driver_id == driver_id)
        
        if device_id:
            q = q.where(Incident.device_id == device_id)
        
        if geohash:
            q = q.where(Incident.geohash == geohash)
        
        rows = session.exec(q).all()
        out = []
        for r in rows:
            out.append({
                "id": r.id,
                "device_id": r.device_id,
                "driver_id": r.driver_id,
                "category": r.category,
                "sub_category": r.sub_category,
                "location": r.location,
                "latitude": r.latitude,
                "longitude": r.longitude,
                "geohash": r.geohash,
                "timestamp": r.timestamp.isoformat(),
                "score": r.score,
                "severity": r.severity,
                "thumbnail": r.thumbnail_path,
            })
        return out
