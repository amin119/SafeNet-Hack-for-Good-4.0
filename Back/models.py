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
