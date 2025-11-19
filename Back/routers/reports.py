from fastapi import APIRouter, Depends, HTTPException
from db import get_session
import services

router = APIRouter()


@router.get("/api/v1/reports/overview")
def reports_overview(session=Depends(get_session)):
    return services.reports_overview(session)


@router.get("/api/v1/reports/accident/{device_id}")
def reports_accident(device_id: str, session=Depends(get_session)):
    res = services.reports_get_accident(session, device_id)
    if res is None:
        raise HTTPException(status_code=404, detail="device not found")
    return res


@router.get("/api/v1/reports/monthly/{device_id}")
def reports_monthly(device_id: str, session=Depends(get_session)):
    res = services.reports_get_monthly(session, device_id)
    if res is None:
        raise HTTPException(status_code=404, detail="device not found")
    return res
