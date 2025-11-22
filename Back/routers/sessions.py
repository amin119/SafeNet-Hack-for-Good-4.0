from fastapi import APIRouter, HTTPException, Depends, BackgroundTasks
from sqlmodel import Session, select
from datetime import datetime
import json

from db import get_session
from models import DrivingSession, NotificationLog, AlertCustomization

router = APIRouter(prefix="/api/v1", tags=["sessions", "v2x"])


@router.post("/sessions/start", response_model=dict)
def start_session(payload: dict, session: Session = Depends(get_session)):
    # expected payload: user_id, vehicle_id, device_id
    user_id = payload.get("user_id")
    if not user_id:
        raise HTTPException(status_code=400, detail="user_id required")
    ds = DrivingSession(user_id=user_id, vehicle_id=payload.get("vehicle_id"), device_id=payload.get("device_id"), started_at=datetime.utcnow(), events_count=0)
    session.add(ds)
    session.commit()
    session.refresh(ds)
    return {"status": "started", "session_id": ds.id}


@router.post("/sessions/stop", response_model=dict)
def stop_session(payload: dict, session: Session = Depends(get_session)):
    sid = payload.get("session_id")
    if not sid:
        raise HTTPException(status_code=400, detail="session_id required")
    ds = session.get(DrivingSession, sid)
    if not ds:
        raise HTTPException(status_code=404, detail="session not found")
    ds.ended_at = datetime.utcnow()
    ds.distance_meters = payload.get("distance_meters")
    ds.events_count = payload.get("events_count", ds.events_count)
    ds.summary = payload.get("summary", ds.summary)
    session.add(ds)
    session.commit()
    return {"status": "stopped", "session_id": ds.id}


@router.post("/v2x/threat_broadcast", response_model=dict)
def v2x_threat_broadcast(payload: dict, background_tasks: BackgroundTasks, session: Session = Depends(get_session)):
    """Accept a broadcasted threat from local V2X network and persist as NotificationLog.
    This is a placeholder that stores the payload and can be extended to call AI/V2X services."""
    user_id = payload.get("user_id")
    notif = NotificationLog(user_id=user_id, device_id=payload.get("device_id"), notif_type=payload.get("type") or "v2x", payload=json.dumps(payload), created_at=datetime.utcnow())
    session.add(notif)
    session.commit()
    session.refresh(notif)

    # placeholder hook: background task could forward to AI microservice
    def _forward_to_ai(nid: int):
        # implement integration here (HTTP call, message bus, etc.)
        return True

    background_tasks.add_task(_forward_to_ai, notif.id)
    return {"status": "received", "id": notif.id}


@router.post("/v2x/receive_threat", response_model=dict)
def v2x_receive_threat(payload: dict, session: Session = Depends(get_session)):
    # Accept inbound threat from external system
    notif = NotificationLog(user_id=payload.get("user_id"), device_id=payload.get("device_id"), notif_type=payload.get("type") or "v2x_in", payload=json.dumps(payload), created_at=datetime.utcnow())
    session.add(notif)
    session.commit()
    session.refresh(notif)
    return {"status": "stored", "id": notif.id}
