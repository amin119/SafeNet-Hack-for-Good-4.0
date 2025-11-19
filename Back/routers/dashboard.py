from fastapi import APIRouter, Depends
from db import get_session
import services

router = APIRouter()


@router.get("/api/v1/dashboard/summary")
def dashboard_summary(session=Depends(get_session)):
    """Return summary metrics for the dashboard."""
    return services.dashboard_summary(session)
