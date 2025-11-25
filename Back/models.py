from sqlmodel import SQLModel, Field
from typing import Optional
from datetime import datetime


class User(SQLModel, table=True):
    """User table for drivers/admins.

    - password is stored hashed in `hashed_password`
    - first created user will be granted `is_admin=True` by signup logic
    - car information is stored directly on the user
    - medical_status stores health conditions as comma-separated string
    - emergency_contact stores contact info as JSON
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    email: str
    full_name: Optional[str] = None
    hashed_password: Optional[str] = None
    is_admin: bool = False
    created_at: Optional[datetime] = None
    
    # Car information
    car_make: Optional[str] = None  # e.g., "Toyota"
    car_model: Optional[str] = None  # e.g., "Camry"
    car_year: Optional[int] = None
    license_plate: Optional[str] = None
    car_color: Optional[str] = None
    # Emergency contact and medical profile fields
    emergency_contact_name: Optional[str] = None
    emergency_number: Optional[str] = None
    birth_date: Optional[datetime] = None
    medical_diabetes: bool = False
    medical_severe_allergies: bool = False
    medical_epilepsy: bool = False
    medical_other: Optional[str] = None
    
    # Medical information
    medical_status: Optional[str] = None  # CSV format: "diabetes,high tension,asthma"
    
    # Emergency contact (JSON format)
    emergency_contact: Optional[str] = None  # JSON: {"name": "John", "phone": "123-456-7890", "relation": "spouse"}
    
    # Privacy & sharing settings
    share_anonymous_location: bool = False
    share_anonymous_crash: bool = False

    # Emergency contact and medical profile fields
    emergency_contact_name: Optional[str] = None
    emergency_number: Optional[str] = None
    birth_date: Optional[datetime] = None
    medical_diabetes: bool = False
    medical_severe_allergies: bool = False
    medical_epilepsy: bool = False
    medical_other: Optional[str] = None


class Device(SQLModel, table=True):
    """Represents a connected device (phone, OBD, camera, etc.).
    
    Now linked to a user so it can access car information.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    device_id: str  # Unique device identifier
    user_id: Optional[int] = Field(default=None, foreign_key="user.id")  # Link to user
    config: Optional[str] = None
    model_version: Optional[str] = None
    device_type: Optional[str] = None  # e.g., "phone", "obd", "camera"
    name: Optional[str] = None
    added_at: Optional[datetime] = None
    # Last known location for the device (kept updated by events)
    last_latitude: Optional[float] = None
    last_longitude: Optional[float] = None
    last_seen_at: Optional[datetime] = None


class Event(SQLModel, table=True):
    """Stores driving events.
    
    Links to both device_id (for device data) and driver_id (for legacy compatibility).
    Includes geohash for location-based routing.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    event_id: Optional[str] = None
    device_id: str  # The device that recorded the event
    driver_id: str  # Driver/device identifier (for data tracking)
    category: str  # "driver" or "environment"
    sub_category: str  # e.g., "drowsiness", "emotions", "distraction", "driving", "accident", "vehicles"
    location: Optional[str] = None
    latitude: float  # Required for geohash
    longitude: float  # Required for geohash
    geohash: str  # Calculated from lat/lon, used for location-based routing
    timestamp: datetime
    payload: Optional[str] = None  # Raw event data as JSON
    thumbnail_path: Optional[str] = None


class Incident(SQLModel, table=True):
    """Stores high-risk incidents derived from events."""
    id: Optional[int] = Field(default=None, primary_key=True)
    device_id: str  # The device that recorded the incident
    driver_id: str  # Driver/device identifier
    category: str  # "driver" or "environment"
    sub_category: str
    location: Optional[str] = None
    latitude: float  # Required for geohash
    longitude: float  # Required for geohash
    geohash: str  # Calculated from lat/lon, used for location-based routing
    timestamp: datetime
    score: float  # Risk score
    severity: str  # "low", "moderate", "high"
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


class Vehicle(SQLModel, table=True):
    """Represents a user's vehicle. Kept for backward compatibility.
    
    Note: Car information is now primarily stored on the User model.
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: Optional[int] = Field(default=None, foreign_key="user.id")
    make: Optional[str] = None
    model: Optional[str] = None
    year: Optional[int] = None
    license_plate: Optional[str] = None
    created_at: Optional[datetime] = None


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

