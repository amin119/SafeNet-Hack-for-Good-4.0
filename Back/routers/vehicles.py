from fastapi import APIRouter, HTTPException, Depends
from sqlmodel import Session, select
from typing import List, Optional
from datetime import datetime

from db import get_session
from models import Vehicle
from schemas import VehicleIn
from utils.crypto import encrypt_text, decrypt_text

router = APIRouter(prefix="/api/v1/vehicles", tags=["vehicles"])


@router.post("/", response_model=dict)
def create_vehicle(payload: VehicleIn, session: Session = Depends(get_session)):
    # Encrypt license_plate at rest if crypto available
    enc_plate = encrypt_text(payload.license_plate)
    v = Vehicle(make=payload.make, model=payload.model, license_plate=enc_plate, created_at=datetime.utcnow())
    session.add(v)
    session.commit()
    session.refresh(v)
    return {"id": v.id, "make": v.make, "model": v.model, "license_plate": payload.license_plate}


@router.get("/", response_model=List[dict])
def list_vehicles(user_id: Optional[int] = None, session: Session = Depends(get_session)):
    q = select(Vehicle)
    if user_id:
        q = q.where(Vehicle.user_id == user_id)
    rows = session.exec(q).all()
    out = []
    for r in rows:
        plate = decrypt_text(r.license_plate) if r.license_plate else None
        out.append({"id": r.id, "user_id": r.user_id, "make": r.make, "model": r.model, "year": r.year, "license_plate": plate, "created_at": r.created_at})
    return out


@router.get("/{vehicle_id}", response_model=dict)
def get_vehicle(vehicle_id: int, session: Session = Depends(get_session)):
    v = session.get(Vehicle, vehicle_id)
    if not v:
        raise HTTPException(status_code=404, detail="vehicle not found")
    plate = decrypt_text(v.license_plate) if v.license_plate else None
    return {"id": v.id, "user_id": v.user_id, "make": v.make, "model": v.model, "year": v.year, "license_plate": plate, "created_at": v.created_at}


@router.put("/{vehicle_id}", response_model=dict)
def update_vehicle(vehicle_id: int, payload: VehicleIn, session: Session = Depends(get_session)):
    v = session.get(Vehicle, vehicle_id)
    if not v:
        raise HTTPException(status_code=404, detail="vehicle not found")
    v.make = payload.make
    v.model = payload.model
    v.license_plate = encrypt_text(payload.license_plate)
    session.add(v)
    session.commit()
    session.refresh(v)
    return {"id": v.id, "make": v.make, "model": v.model, "license_plate": payload.license_plate}


@router.delete("/{vehicle_id}", response_model=dict)
def delete_vehicle(vehicle_id: int, session: Session = Depends(get_session)):
    v = session.get(Vehicle, vehicle_id)
    if not v:
        raise HTTPException(status_code=404, detail="vehicle not found")
    session.delete(v)
    session.commit()
    return {"status": "deleted", "id": vehicle_id}
