from sqlmodel import SQLModel, Field
from typing import Optional
from datetime import datetime


class Device(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    device_id: str
    config: Optional[str] = None
    model_version: Optional[str] = None


class Event(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    event_id: Optional[str] = None
    device_id: str
    timestamp: datetime
    payload: Optional[str] = None
    thumbnail_path: Optional[str] = None


class Incident(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    device_id: str
    timestamp: datetime
    score: float
    severity: str
    thumbnail_path: Optional[str] = None
    payload: Optional[str] = None


class AdminSettings(SQLModel, table=True):
    """Singleton-style table to store admin/profile/settings for the app.

    The frontend `Settings.jsx` expects fields like full name, email, language,
    theme and notification toggles. We store them here and return/update via
    API endpoints.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    full_name: Optional[str] = None
    email: Optional[str] = None
    language: Optional[str] = "English (United States)"
    theme: Optional[str] = "light"
    alerts_on: bool = True
    weekly_summary: bool = True
    policy_notifications: bool = False
    data_retention_days: Optional[int] = 365

class User(SQLModel, table=True):
    """Simple user table for admin users / signups.

    - password is stored hashed in `hashed_password`
    - first created user will be granted `is_admin=True` by signup logic
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    email: str
    full_name: Optional[str] = None
    car_mark: Optional[str] = None
    car_model: Optional[str] = None
    license_plate: Optional[str] = None
    hashed_password: Optional[str] = None
    is_admin: bool = False
    created_at: Optional[datetime] = None
    share_anonymous_location: bool = False
    share_anonymous_crash: bool = False
