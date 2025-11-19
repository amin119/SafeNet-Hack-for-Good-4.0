from fastapi import APIRouter, Depends, HTTPException
from db import get_session
import services

router = APIRouter()


@router.get("/api/v1/settings")
def get_settings(session=Depends(get_session)):
    """Return current application settings."""
    return services.get_settings(session)


@router.put("/api/v1/settings")
def put_settings(payload: dict, session=Depends(get_session)):
    """Update application settings. Accepts a JSON payload with the keys used by the frontend."""
    res = services.update_settings(session, payload)
    return res
