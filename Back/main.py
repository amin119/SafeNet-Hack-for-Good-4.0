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

# --- Import your existing modules ---
from models import Device, Event, Incident
from rules import compute_risk, severity_from_score
from storage import save_thumbnail
from dotenv import load_dotenv # <--- ADDED

from routers.drivers import router as drivers_router
from routers.dashboard import router as dashboard_router
from routers.reports import router as reports_router
from routers.settings import router as settings_router
from routers.auth import router as auth_router
from routers.events import router as events_router
from routers.devices import router as devices_router
from routers.alerts import router as alerts_router

load_dotenv() # <--- Loads the .env file
# --- MQTT CONFIGURATION ---
# Using Port 8883 (Standard TLS) for Python Client
BROKER_HOST = os.getenv("BROKER_HOST")
# We cast port to int, defaulting to 8883 if missing
BROKER_PORT = int(os.getenv("BROKER_PORT", 8883)) 
MQTT_USERNAME = os.getenv("MQTT_USERNAME")
MQTT_PASSWORD = os.getenv("MQTT_PASSWORD")
TOPIC_PREFIX = "/events/"


# Global MQTT Client
mqtt_client = mqtt.Client(client_id=f"FastAPI_Server_{uuid.uuid4().hex[:8]}")

# --- LIFESPAN MANAGER ---
# This replaces @app.on_event("startup") to handle both DB and MQTT
@asynccontextmanager
async def lifespan(app: FastAPI):
    # 1. DATABASE STARTUP
    # (Preserving your original logic to create tables)
    SQLModel.metadata.create_all(engine)
    
    # 2. MQTT STARTUP
    print("🚀 [STARTUP] Connecting to MQTT Broker...")
    mqtt_client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
    mqtt_client.tls_set(cert_reqs=ssl.CERT_REQUIRED, tls_version=ssl.PROTOCOL_TLS)
    
    try:
        mqtt_client.connect(BROKER_HOST, BROKER_PORT, 60)
        mqtt_client.loop_start() # Starts the background network loop
        print("✅ [MQTT] Connected successfully.")
    except Exception as e:
        print(f"❌ [MQTT] Connection Failed: {e}")

    yield # Application runs here

    # 3. MQTT SHUTDOWN
    print("🛑 [SHUTDOWN] Disconnecting MQTT...")
    mqtt_client.loop_stop()
    mqtt_client.disconnect()

# --- APP DEFINITION ---
app = FastAPI(title="Driving Risk Prototype API", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# --- ENDPOINTS ---


# Include all routers


app.include_router(drivers_router)
app.include_router(dashboard_router)
app.include_router(reports_router)
app.include_router(settings_router)
app.include_router(auth_router)
app.include_router(events_router)
app.include_router(devices_router)
app.include_router(alerts_router)

# Include users router if it exists
try:
    from routers.users import router as users_router
    app.include_router(users_router)
except ImportError:
    pass


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)