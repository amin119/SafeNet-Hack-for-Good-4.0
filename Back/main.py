from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlmodel import SQLModel
from db import engine
from contextlib import asynccontextmanager
from sqlmodel import SQLModel, Session, select
from db import engine, get_session
from typing import Optional, List
from datetime import datetime
import uuid
import json
import ssl
import paho.mqtt.client as mqtt
import pygeohash as pgh
import os
from models import Device, Event, Incident
from rules import compute_risk, severity_from_score
from storage import save_thumbnail
from dotenv import load_dotenv 

from routers.drivers import router as drivers_router
from routers.dashboard import router as dashboard_router
from routers.reports import router as reports_router
from routers.settings import router as settings_router
from routers.auth import router as auth_router
from routers.events import router as events_router
from routers.devices import router as devices_router
from routers.alerts import router as alerts_router
from routers.users import router as users_router

load_dotenv() 


# MQTT
BROKER_HOST = os.getenv("BROKER_HOST")

BROKER_PORT = int(os.getenv("BROKER_PORT", 8883)) 
MQTT_USERNAME = os.getenv("MQTT_USERNAME")
MQTT_PASSWORD = os.getenv("MQTT_PASSWORD")
TOPIC_PREFIX = "/events/"



mqtt_client = mqtt.Client(client_id=f"FastAPI_Server_{uuid.uuid4().hex[:8]}")



@asynccontextmanager
async def lifespan(app: FastAPI):
    # 1. DATABASE STARTUP
    SQLModel.metadata.create_all(engine)
    # Lightweight sqlite migration: add missing user/profile columns if absent
    try:
        from sqlalchemy import text
        with engine.connect() as conn:
            if engine.dialect.name == 'sqlite':
                res = conn.execute(text("PRAGMA table_info('user')")).all()
                existing_cols = {r[1] for r in res}
                needed = {
                    'car_make': "TEXT",
                    'car_model': "TEXT",
                    'car_year': "INTEGER",
                    'license_plate': "TEXT",
                    'car_color': "TEXT",
                    'share_anonymous_location': "BOOLEAN",
                    'share_anonymous_crash': "BOOLEAN",
                    'full_name': "TEXT",
                    'birth_date': "TEXT",
                    'emergency_contact_name': "TEXT",
                    'emergency_number': "TEXT",
                    'medical_diabetes': "BOOLEAN",
                    'medical_severe_allergies': "BOOLEAN",
                    'medical_epilepsy': "BOOLEAN",
                    'medical_other': "TEXT",
                    'avatar_path': "TEXT",
                }
                for col, coltype in needed.items():
                    if col not in existing_cols:
                        try:
                            conn.execute(text(f"ALTER TABLE user ADD COLUMN {col} {coltype}"))
                            print(f"[MIGRATE] Added column user.{col}")
                        except Exception as _e:
                            print(f"[MIGRATE] Failed to add column {col}: {_e}")
    except Exception as _e:
        print(f"[MIGRATE] Migration check skipped: {_e}")
    
    # 2. MQTT STARTUP
    print("[STARTUP] Connecting to MQTT Broker...")
    mqtt_client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
    mqtt_client.tls_set(cert_reqs=ssl.CERT_REQUIRED, tls_version=ssl.PROTOCOL_TLS)
    
    try:
        mqtt_client.connect(BROKER_HOST, BROKER_PORT, 60)
        mqtt_client.loop_start() 
        print("[MQTT] Connected successfully.")
    except Exception as e:
        print(f"[MQTT] Connection Failed: {e}")

    # 3. INJECT mqtt_client into events router
    from routers import events as events_module
    events_module.mqtt_client = mqtt_client

    yield 

    # MQTT SHUTDOWN
    print("🛑 [SHUTDOWN] Disconnecting MQTT...")
    mqtt_client.loop_stop()
    mqtt_client.disconnect()

# APP
app = FastAPI(title="Driving Risk Prototype API", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)




# Include routers
app.include_router(drivers_router)
app.include_router(dashboard_router)
app.include_router(reports_router)
app.include_router(settings_router)
app.include_router(auth_router)
app.include_router(events_router)
app.include_router(devices_router)
app.include_router(alerts_router)
app.include_router(users_router)




if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)