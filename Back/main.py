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
                    'medical_status': "TEXT",
                    'avatar_path': "TEXT",
                }
                for col, coltype in needed.items():
                    if col not in existing_cols:
                        try:
                            conn.execute(text(f"ALTER TABLE user ADD COLUMN {col} {coltype}"))
                            print(f"[MIGRATE] Added column user.{col}")
                        except Exception as _e:
                            print(f"[MIGRATE] Failed to add column {col}: {_e}")
                # Also ensure device table has last location columns
                res_dev = conn.execute(text("PRAGMA table_info('device')")).all()
                existing_dev_cols = {r[1] for r in res_dev}
                device_needed = {
                    'last_latitude': 'REAL',
                    'last_longitude': 'REAL',
                    'last_seen_at': 'TEXT'
                }
                for col, coltype in device_needed.items():
                    if col not in existing_dev_cols:
                        try:
                            conn.execute(text(f"ALTER TABLE device ADD COLUMN {col} {coltype}"))
                            print(f"[MIGRATE] Added column device.{col}")
                        except Exception as _e:
                            print(f"[MIGRATE] Failed to add column device.{col}: {_e}")
    except Exception as _e:
        print(f"[MIGRATE] Migration check skipped: {_e}")
    
    # 2. MQTT STARTUP
    print("[STARTUP] Configuring MQTT Broker connection...")
    # Use a local variable 'client' so we can set to None if connect fails or is skipped
    client = mqtt_client
    if not BROKER_HOST:
        print("[MQTT] BROKER_HOST not set; skipping MQTT connect and publish will be disabled.")
        client = None
    else:
        try:
            client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
        except Exception as e:
            print(f"[MQTT] username_pw_set warning: {e}")

        # If running on standard unencrypted MQTT port (1883), avoid TLS to increase compatibility
        try:
            if BROKER_PORT == 1883:
                try:
                    client.connect(BROKER_HOST, BROKER_PORT, 60)
                    client.loop_start()
                    print(f"[MQTT] Connected (plain) to {BROKER_HOST}:{BROKER_PORT}")
                except Exception as e:
                    print(f"[MQTT] Plain connect failed: {e}")
                    client = None
            else:
                # Attempt TLS connect, but be tolerant if tls_set fails (dev setups may not supply certs)
                try:
                    client.tls_set(cert_reqs=ssl.CERT_REQUIRED, tls_version=ssl.PROTOCOL_TLS)
                except Exception as e:
                    print(f"[MQTT] tls_set warning: {e} (will still attempt connect)")
                try:
                    client.connect(BROKER_HOST, BROKER_PORT, 60)
                    client.loop_start()
                    print(f"[MQTT] Connected (TLS) to {BROKER_HOST}:{BROKER_PORT}")
                except Exception as e:
                    print(f"[MQTT] TLS connect failed: {e}")
                    client = None
        except Exception as e:
            print(f"[MQTT] Unexpected error during MQTT setup: {e}")

    # 3. INJECT mqtt_client into events router (None if not connected/skipped)
    from routers import events as events_module
    events_module.mqtt_client = client

    yield 

    # MQTT SHUTDOWN (only if a client was connected)
    try:
        if client:
            print("🛑 [SHUTDOWN] Disconnecting MQTT...")
            try:
                client.loop_stop()
            except Exception:
                pass
            try:
                client.disconnect()
            except Exception:
                pass
    except Exception:
        pass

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