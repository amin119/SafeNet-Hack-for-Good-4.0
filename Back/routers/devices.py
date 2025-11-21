from fastapi import APIRouter, HTTPException, Depends
from sqlmodel import Session, select
from typing import List, Optional
from datetime import datetime

from db import get_session
from models import ConnectedDevice
from schemas import DeviceConnectIn

router = APIRouter(prefix="/api/v1/devices", tags=["devices"])


@router.post("/", response_model=dict)
def create_device(payload: dict, session: Session = Depends(get_session)):
    # payload expected to contain device_id, user_id, vehicle_id, name, device_type
    device_id = payload.get("device_id")
    if not device_id:
        raise HTTPException(status_code=400, detail="device_id required")
    dev = ConnectedDevice(device_id=device_id, user_id=payload.get("user_id"), vehicle_id=payload.get("vehicle_id"), name=payload.get("name"), device_type=payload.get("device_type"), config=payload.get("config"), added_at=datetime.utcnow())
    session.add(dev)
    session.commit()
    session.refresh(dev)
    return {"id": dev.id, "device_id": dev.device_id, "user_id": dev.user_id, "vehicle_id": dev.vehicle_id, "name": dev.name, "device_type": dev.device_type}


@router.get("/", response_model=List[dict])
def list_devices(user_id: Optional[int] = None, vehicle_id: Optional[int] = None, session: Session = Depends(get_session)):
    q = select(ConnectedDevice)
    if user_id:
        q = q.where(ConnectedDevice.user_id == user_id)
    if vehicle_id:
        q = q.where(ConnectedDevice.vehicle_id == vehicle_id)
    rows = session.exec(q).all()
    out = []
    for r in rows:
        out.append({"id": r.id, "device_id": r.device_id, "user_id": r.user_id, "vehicle_id": r.vehicle_id, "name": r.name, "device_type": r.device_type, "added_at": r.added_at})
    return out


@router.post("/connect_camera", response_model=dict)
def connect_camera(payload: DeviceConnectIn, session: Session = Depends(get_session)):
    # pairing flow: create or update existing connected device entry
    q = select(ConnectedDevice).where(ConnectedDevice.device_id == payload.device_identifier)
    dev = session.exec(q).first()
    if dev:
        # already exists, touch timestamp
        dev.added_at = datetime.utcnow()
        session.add(dev)
        session.commit()
        session.refresh(dev)
        return {"status": "updated", "device_id": dev.device_id}

    new = ConnectedDevice(device_id=payload.device_identifier, added_at=datetime.utcnow())
    session.add(new)
    session.commit()
    session.refresh(new)
    return {"status": "paired", "device_id": new.device_id}


@router.delete("/{id}", response_model=dict)
def delete_device(id: int, session: Session = Depends(get_session)):
    dev = session.get(ConnectedDevice, id)
    if not dev:
        raise HTTPException(status_code=404, detail="device not found")
    session.delete(dev)
    session.commit()
    return {"status": "deleted", "id": id}
