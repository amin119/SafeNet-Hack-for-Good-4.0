from fastapi import APIRouter, HTTPException
from sqlmodel import Session, select
from db import engine
from models import Device
import json

router = APIRouter()


@router.post("/api/v1/devices/{device_id}/config")
def update_device_config(device_id: str, config: dict):
    """Update device configuration"""
    with Session(engine) as session:
        q = select(Device).where(Device.device_id == device_id)
        dev = session.exec(q).first()
        if not dev:
            dev = Device(device_id=device_id, config=json.dumps(config))
            session.add(dev)
        else:
            dev.config = json.dumps(config)
            session.add(dev)
        session.commit()
        return {"device_id": device_id, "config": config}


@router.get("/api/v1/devices")
def list_devices():
    """List all devices"""
    with Session(engine) as session:
        q = select(Device)
        rows = session.exec(q).all()
        return [{"device_id": r.device_id, "config": json.loads(r.config) if r.config else {}} for r in rows]


@router.get("/api/v1/devices/{device_id}")
def get_device(device_id: str):
    """Get device details"""
    with Session(engine) as session:
        q = select(Device).where(Device.device_id == device_id)
        dev = session.exec(q).first()
        if not dev:
            raise HTTPException(status_code=404, detail="device not found")
        return {"device_id": dev.device_id, "config": json.loads(dev.config) if dev.config else {}}
