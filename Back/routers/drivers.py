from fastapi import APIRouter, Depends, HTTPException
from typing import List
from db import get_session
import services

router = APIRouter()


@router.get("/api/v1/drivers")
def list_drivers(session=Depends(get_session)):
    return services.list_drivers(session)


@router.get("/api/v1/drivers/{device_id}")
def get_driver(device_id: str, session=Depends(get_session), limit: int = 10):
    res = services.get_driver(session, device_id, limit=limit)
    if res is None:
        raise HTTPException(status_code=404, detail="device not found")
    return res
