import os
import sys
from pathlib import Path

import pytest


def setup_module(module):
    """Ensure the Back package is first on sys.path and configure a test SQLite engine before importing the app."""
    # Add the Back folder to sys.path so imports like `from routers.events import router` work
    back_dir = Path(__file__).resolve().parents[1]
    if str(back_dir) not in sys.path:
        sys.path.insert(0, str(back_dir))


def test_post_event_creates_and_returns_event(monkeypatch):
    # Use an in-memory SQLite engine for tests and patch db.engine before importing main
    from sqlmodel import create_engine, SQLModel

    # Ensure MQTT is skipped in tests
    monkeypatch.delenv("BROKER_HOST", raising=False)

    import db

    test_engine = create_engine("sqlite:///:memory:", connect_args={"check_same_thread": False})
    # Replace the engine in the db module
    db.engine = test_engine
    # Create tables
    SQLModel.metadata.create_all(test_engine)

    # Now import the FastAPI app (this will import routers which will use db.engine)
    from main import app
    from fastapi.testclient import TestClient

    payload = {
        "category": "driver",
        "sub_category": "drowsiness",
        "device_id": "test-device-1",
        "latitude": 40.73,
        "longitude": -73.93,
    }

    with TestClient(app) as client:
        resp = client.post("/api/v1/events", json=payload)

    assert resp.status_code == 200, f"Unexpected status: {resp.status_code} - {resp.text}"
    data = resp.json()
    assert data.get("status") == "stored"
    assert "event_id" in data
    assert "publish_data" in data
    assert data["saved_data"]["latitude"] == pytest.approx(40.73, rel=1e-6)
    assert data["saved_data"]["longitude"] == pytest.approx(-73.93, rel=1e-6)
