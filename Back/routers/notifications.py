from fastapi import APIRouter, HTTPException, Depends
from sqlmodel import Session, select
from typing import List, Optional
from datetime import datetime

from db import get_session
from models import NotificationLog

router = APIRouter(prefix="/api/v1/notifications", tags=["notifications"])


@router.get("/history", response_model=List[dict])
def notifications_history(user_id: Optional[int] = None, limit: int = 50, session: Session = Depends(get_session)):
    q = select(NotificationLog).order_by(NotificationLog.created_at.desc())
    if user_id:
        q = q.where(NotificationLog.user_id == user_id)
    rows = session.exec(q).all()
    out = []
    for r in rows[:limit]:
        out.append({
            "id": r.id,
            "user_id": r.user_id,
            "device_id": r.device_id,
            "type": r.notif_type,
            "payload": r.payload,
            "created_at": r.created_at,
            "read": bool(r.read),
        })
    return out


@router.put("/{notif_id}/read", response_model=dict)
def mark_notification_read(notif_id: int, session: Session = Depends(get_session)):
    n = session.get(NotificationLog, notif_id)
    if not n:
        raise HTTPException(status_code=404, detail="notification not found")
    n.read = True
    session.add(n)
    session.commit()
    return {"status": "ok", "id": notif_id}
