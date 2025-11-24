from fastapi import APIRouter, Depends, Query
from db import get_session
import services
import auth

router = APIRouter()


@router.get("/api/v1/dashboard/summary")
def dashboard_summary(session=Depends(get_session), current_user=Depends(auth.require_admin)):
    """Return summary metrics for the dashboard. Admins only."""
    return services.dashboard_summary(session)


@router.get("/api/v1/dashboard/events")
def list_events(
    session=Depends(get_session),
    current_user=Depends(auth.require_admin),
    device_id: str = Query(None, description="Filter by device_id"),
    category: str = Query(None, description="Filter by category (driver/environment)"),
    sub_category: str = Query(None, description="Filter by sub_category"),
    limit: int = Query(50, ge=1, le=500, description="Max results"),
    offset: int = Query(0, ge=0, description="Pagination offset"),
):
    """List all events with optional filters. Admins only.
    
    Query parameters:
    - device_id: Filter by specific device
    - category: Filter by category (driver or environment)
    - sub_category: Filter by sub_category (drowsiness, emotions, distraction, driving, accident, vehicles)
    - limit: Number of results to return (default 50, max 500)
    - offset: Pagination offset (default 0)
    """
    return services.list_events(session, device_id=device_id, category=category, sub_category=sub_category, limit=limit, offset=offset)
