from fastapi import APIRouter, HTTPException, UploadFile, File, Form, BackgroundTasks, Query, Depends
from datetime import datetime, timezone
import uuid
import json
import time
import math
from sqlmodel import Session, select
from db import engine, get_session
from models import Event, Incident, Device, User
from storage import save_thumbnail
from utils import geohash

router = APIRouter()

# Will be set by main.py
mqtt_client = None

# Hardcoded driver fallback position (used when device/user location isn't available)
# Named clearly for downstream consumers
DRIVER_FALLBACK_LATITUDE = 40.712776   # New York City (example)
DRIVER_FALLBACK_LONGITUDE = -74.005974


def haversine_distance_meters(lat1, lon1, lat2, lon2):
    """Calculate distance between two points in meters using the Haversine formula."""
    # convert decimal degrees to radians
    rlat1, rlon1, rlat2, rlon2 = map(math.radians, [lat1, lon1, lat2, lon2])
    dlat = rlat2 - rlat1
    dlon = rlon2 - rlon1
    a = math.sin(dlat/2)**2 + math.cos(rlat1) * math.cos(rlat2) * math.sin(dlon/2)**2
    c = 2 * math.asin(math.sqrt(a))
    R = 6371000  # Radius of earth in meters
    return R * c


@router.post("/api/v1/snapshots")
async def upload_snapshot(device_id: str = Form(...), timestamp: str = Form(...), file: UploadFile = File(...)):
    """Upload a snapshot from a device"""
    filename = f"{device_id}_{int(datetime.utcnow().timestamp())}_{uuid.uuid4().hex[:8]}_{file.filename}"
    relpath, size = await save_thumbnail(file, filename)
    return {"path": relpath, "size": size}


@router.post("/api/v1/events")
async def post_event(background_tasks: BackgroundTasks, event: dict):
    """Post a driving event with geohash calculation and car info enrichment.
    0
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
    category = event.get("category")
    sub_category = event.get("sub_category")
    device_id = event.get("device_id")
    latitude = event.get("latitude")
    longitude = event.get("longitude")
    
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
    
    ts_raw = event.get("timestamp")
    try:
        ts = datetime.fromisoformat(ts_raw.replace("Z", "+00:00")) if ts_raw else datetime.now(timezone.utc)
    except Exception:
        ts = datetime.now(timezone.utc)
    
    # Calculate geohash
    gh = geohash(latitude, longitude, precision=6)
    
    # Fetch device and car details
    car_make = None
    car_model = None
    car_color = None
    driver_id = device_id  # Default to device_id
    # Medical / profile fields (defaults will be used if not present on user)
    medical_diabetes = False
    medical_severe_allergies = False
    medical_epilepsy = False
    medical_other = None
    emergency_contact_name = None
    emergency_number = None
    birth_date = None
    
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
                # Try to read medical/profile fields if present on the User model
                medical_diabetes = bool(getattr(user, 'medical_diabetes', False))
                medical_severe_allergies = bool(getattr(user, 'medical_severe_allergies', False))
                medical_epilepsy = bool(getattr(user, 'medical_epilepsy', False))
                medical_other = getattr(user, 'medical_other', None)
                emergency_contact_name = getattr(user, 'emergency_contact_name', None)
                emergency_number = getattr(user, 'emergency_number', None)
                # birth_date may be stored as a date string or datetime; normalize to ISO string when possible
                bd = getattr(user, 'birth_date', None)
                try:
                    birth_date = bd.isoformat() if hasattr(bd, 'isoformat') else (str(bd) if bd is not None else None)
                except Exception:
                    birth_date = str(bd) if bd is not None else None
        
        # Store event
        # Determine driver position (try device/user fields if present, otherwise fallback)
        driver_latitude = None
        driver_longitude = None
        try:
            driver_latitude = getattr(device, 'last_latitude', None) or getattr(user, 'last_latitude', None)
            driver_longitude = getattr(device, 'last_longitude', None) or getattr(user, 'last_longitude', None)
        except Exception:
            driver_latitude = None
            driver_longitude = None
        if driver_latitude is None or driver_longitude is None:
            driver_latitude = DRIVER_FALLBACK_LATITUDE
            driver_longitude = DRIVER_FALLBACK_LONGITUDE

        # compute distance (meters) between the event location and the driver's position
        try:
            distance_meters = haversine_distance_meters(latitude, longitude, float(driver_latitude), float(driver_longitude))
        except Exception:
            distance_meters = None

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
            # Profile & medical fields
            "medical_diabetes": medical_diabetes,
            "medical_severe_allergies": medical_severe_allergies,
            "medical_epilepsy": medical_epilepsy,
            "medical_other": medical_other,
            "birth_date": birth_date
            ,
            # Driver position and computed distance
            "driver_latitude": driver_latitude,
            "driver_longitude": driver_longitude,
            "distance_meters": distance_meters,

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
            payload=json.dumps(event)
        )
        # Persist last-known device location so future events use real driver positions
        if device:
            try:
                device.last_latitude = float(latitude)
                device.last_longitude = float(longitude)
                device.last_seen_at = ts
                session.add(device)
            except Exception:
                # ignore persistence errors for device updates so event saving isn't blocked
                pass

        session.add(ev)
        session.commit()
        session.refresh(ev)
    
    # Publish to MQTT if client is connected
    # Publish to MQTT if client is connected
    try:
        client_connected = mqtt_client and getattr(mqtt_client, "is_connected", lambda: False)()
    except Exception:
        client_connected = False

    if client_connected:
        target_topic = f"/events/{gh}"
        payload_str = json.dumps(to_send, indent=2)
        try:
            result = mqtt_client.publish(target_topic, payload_str, qos=1)
            rc = getattr(result, "rc", None)
            print(f"[MQTT] Published to {target_topic}: rc={rc}")
        except Exception as e:
            print(f"[MQTT ERROR] Failed to publish: {e}")
    else:
        print(f"[MQTT] Client not connected; skipping publish for geohash {gh}")
    
    # Return event data with car details (for publishing to broker)
    return {
        "event_id": ev.event_id,
        "status": "stored",
        "geohash": gh,
        "topic": f"/events/{gh}",
        # Data to publish to broker
        "publish_data": {
            "category": category,
            "sub_category": sub_category,
            "latitude": latitude,
            "longitude": longitude,
            "car_make": car_make,
            "car_model": car_model,
            "car_color": car_color,
            "medical_diabetes": medical_diabetes,
            "medical_severe_allergies": medical_severe_allergies,
            "medical_epilepsy": medical_epilepsy,
            "medical_other": medical_other,
            "emergency_contact_name": emergency_contact_name,
            "emergency_number": emergency_number,
            "birth_date": birth_date
            ,
            "driver_latitude": driver_latitude,
            "driver_longitude": driver_longitude,
            "distance_meters": distance_meters
        },
        # Data saved to database
        "saved_data": {
            "event_id": ev.event_id,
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
