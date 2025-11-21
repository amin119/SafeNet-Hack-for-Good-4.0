from fastapi import FastAPI, HTTPException, UploadFile, File, Form, BackgroundTasks, Query, Depends
from fastapi.middleware.cors import CORSMiddleware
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




@app.post("/api/v1/events")
async def post_event(background_tasks: BackgroundTasks, event: dict):
    # Validate minimal fields
    device_id = event.get("device_id")
    ts_raw = event.get("timestamp")
    if not device_id or not ts_raw:
        raise HTTPException(status_code=400, detail="device_id and timestamp required")

    try:
        ts = datetime.fromisoformat(ts_raw.replace("Z", "+00:00"))
    except Exception:
        ts = datetime.utcnow()

    # compute risk
    score = compute_risk(event)
    severity = severity_from_score(score)

    # store event and maybe incident
    with Session(engine) as session:
        ev = Event(event_id=str(uuid.uuid4()), device_id=device_id, timestamp=ts, payload=json.dumps(event))
        session.add(ev)
        session.commit()
        session.refresh(ev)

        incident_id = None
        if severity in ("moderate", "high"):
            inc = Incident(device_id=device_id, timestamp=ts, score=score, severity=severity, payload=json.dumps(event))
            session.add(inc)
            session.commit()
            session.refresh(inc)
            incident_id = inc.id

    # --- NEW MQTT PUBLISHING LOGIC ---
    # Only attempts to publish if connected, ensuring API robustness
    if mqtt_client.is_connected():
        try:
            lat = event.get("latitude")
            lon = event.get("longitude")
            
            if lat is not None and lon is not None:
                # Calculate Geohash (Precision 6)
                geohash = pgh.encode(float(lat), float(lon), precision=6)
                target_topic = f"{TOPIC_PREFIX}{geohash}"
                
                # Add extra metadata to the event for the subscriber
                mqtt_payload = event.copy()
                mqtt_payload["geohash"] = geohash
                mqtt_payload["risk_score"] = score
                mqtt_payload["severity"] = severity
                
                mqtt_client.publish(target_topic, json.dumps(mqtt_payload), qos=1)
                print(f"📤 [MQTT] Event sent to {target_topic}")
        except Exception as e:
            # Log error but do not fail the HTTP request
            print(f"⚠️ [MQTT] Failed to publish: {e}")
    # ---------------------------------

    return {"risk_score": score, "severity": severity, "incident_id": incident_id}


@app.get("/api/v1/incidents")
def list_incidents(from_ts: Optional[str] = Query(None), to_ts: Optional[str] = Query(None), severity: Optional[str] = Query(None)):
    with Session(engine) as session:
        q = select(Incident)
        if from_ts:
            try:
                fdt = datetime.fromisoformat(from_ts.replace("Z", "+00:00"))
                q = q.where(Incident.timestamp >= fdt)
            except Exception:
                pass
        if to_ts:
            try:
                tdt = datetime.fromisoformat(to_ts.replace("Z", "+00:00"))
                q = q.where(Incident.timestamp <= tdt)
            except Exception:
                pass
        if severity:
            q = q.where(Incident.severity == severity)
        rows = session.exec(q).all()
        out = []
        for r in rows:
            out.append({
                "id": r.id,
                "device_id": r.device_id,
                "timestamp": r.timestamp.isoformat(),
                "score": r.score,
                "severity": r.severity,
                "thumbnail": r.thumbnail_path,
            })
        return out


# include drivers router (refactored)
from routers.drivers import router as drivers_router
app.include_router(drivers_router)
from routers.dashboard import router as dashboard_router
app.include_router(dashboard_router)
from routers.reports import router as reports_router
app.include_router(reports_router)
from routers.settings import router as settings_router
app.include_router(settings_router)
from routers.auth import router as auth_router
app.include_router(auth_router)


@app.post("/api/v1/devices/{device_id}/config")
def update_device_config(device_id: str, config: dict):
    with Session(engine) as session:
        q = select(Device).where(Device.device_id == device_id)
        dev = session.exec(q).first()
        if not dev:
            dev = Device(device_id=device_id, config=json.dumps(config))
            session.add(dev)
        else:
            dev.config = json.dumps(config)
            session.add(dev)
        session.commit()
        return {"device_id": device_id, "config": config}


class Ack(BaseException):
    pass


@app.post("/api/v1/alerts/ack")
def ack_alert(payload: dict):
    # minimal ack processing
    alert_id = payload.get("alert_id")
    who = payload.get("ack_by")
    if not alert_id or not who:
        raise HTTPException(status_code=400, detail="alert_id and ack_by required")
    # In a full system we'd mark incident/alert as acknowledged.
    return {"alert_id": alert_id, "ack_by": who, "status": "acknowledged"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)