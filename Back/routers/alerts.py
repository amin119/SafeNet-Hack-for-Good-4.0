from fastapi import APIRouter, HTTPException

router = APIRouter()


@router.post("/api/v1/alerts/ack")
def ack_alert(payload: dict):
    """Acknowledge an alert"""
    alert_id = payload.get("alert_id")
    who = payload.get("ack_by")
    if not alert_id or not who:
        raise HTTPException(status_code=400, detail="alert_id and ack_by required")
    # In a full system we'd mark incident/alert as acknowledged.
    return {"alert_id": alert_id, "ack_by": who, "status": "acknowledged"}
