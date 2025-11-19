from fastapi import APIRouter, Depends
from db import get_session
import services
import auth

router = APIRouter()


@router.get("/api/v1/dashboard/summary")
def dashboard_summary(session=Depends(get_session), current_user=Depends(auth.require_admin)):
    """Return summary metrics for the dashboard. Admins only."""
    return services.dashboard_summary(session)
