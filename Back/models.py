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


class Vehicle(SQLModel, table=True):
    """Represents a user's vehicle. Kept simple and additive so the Dashboard
    remains compatible with existing payloads.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: Optional[int] = Field(default=None, foreign_key="user.id")
    make: Optional[str] = None
    model: Optional[str] = None
    year: Optional[int] = None
    license_plate: Optional[str] = None
    created_at: Optional[datetime] = None


class ConnectedDevice(SQLModel, table=True):
    """Represents additional devices (cameras, OBD, etc.) paired to a user/vehicle."""
    id: Optional[int] = Field(default=None, primary_key=True)
    device_id: str
    user_id: Optional[int] = Field(default=None, foreign_key="user.id")
    vehicle_id: Optional[int] = Field(default=None, foreign_key="vehicle.id")
    name: Optional[str] = None
    device_type: Optional[str] = None
    config: Optional[str] = None
    added_at: Optional[datetime] = None


class PrivacySettings(SQLModel, table=True):
    """Per-user privacy settings (additive).

    Storing booleans as explicit fields keeps the API stable and easy to query.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="user.id")
    share_location: bool = False
    share_crash: bool = False
    data_sharing_consent: bool = False
    created_at: Optional[datetime] = None


class AlertCustomization(SQLModel, table=True):
    """User-level alert customization/preferences.

    `channels` is stored as a small CSV string for simplicity (e.g. "email,push").
    Complex rules can be stored in `custom_rules` as a JSON string.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="user.id")
    high_risk_threshold: Optional[int] = 80
    alerts_enabled: bool = True
    channels: Optional[str] = None
    custom_rules: Optional[str] = None
    created_at: Optional[datetime] = None


class DrivingSession(SQLModel, table=True):
    """Tracks a driving session (start/stop) and basic aggregates."""
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: Optional[int] = Field(default=None, foreign_key="user.id")
    vehicle_id: Optional[int] = Field(default=None, foreign_key="vehicle.id")
    device_id: Optional[str] = None
    started_at: Optional[datetime] = None
    ended_at: Optional[datetime] = None
    distance_meters: Optional[float] = None
    events_count: Optional[int] = None
    summary: Optional[str] = None


class NotificationLog(SQLModel, table=True):
    """Record of notifications generated/sent by the system."""
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: Optional[int] = Field(default=None, foreign_key="user.id")
    device_id: Optional[str] = None
    notif_type: Optional[str] = None
    payload: Optional[str] = None
    created_at: Optional[datetime] = None
    read: bool = False


class PasswordResetToken(SQLModel, table=True):
    """Simple one-time token for password resets.

    A production system should use short-lived signed tokens and email delivery.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="user.id")
    token: str
    expires_at: Optional[datetime] = None
    used: bool = False

