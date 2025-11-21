from pydantic import BaseModel, EmailStr, Field, conint
from typing import Optional
from datetime import datetime
from enum import Enum


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"


class UserCreate(BaseModel):
    email: EmailStr
    password: str
    confirm_password: str
    first_name: Optional[str] = None
    last_name: Optional[str] = None


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class UserOut(BaseModel):
    id: int
    email: EmailStr
    first_name: Optional[str] = None
    last_name: Optional[str] = None
    is_admin: bool = False
    created_at: Optional[datetime] = None


class PrivacySettingsIn(BaseModel):
    share_driving_risk_data: Optional[bool] = False
    share_anonymous_crash_data: Optional[bool] = False


class AlertCustomizationIn(BaseModel):
    drowsy_driver_enabled: Optional[bool] = True
    aggressive_acceleration_enabled: Optional[bool] = True
    hard_braking_enabled: Optional[bool] = True
    collision_warning_enabled: Optional[bool] = True
    alert_volume: Optional[conint(ge=0, le=100)] = 80
    vibration_enabled: Optional[bool] = True


class VehicleIn(BaseModel):
    make: str
    model: str
    license_plate: str


class DeviceConnectIn(BaseModel):
    device_identifier: str
