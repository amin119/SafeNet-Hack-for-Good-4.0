import os
from fastapi.testclient import TestClient
from main import app

client = TestClient(app)


def test_vehicle_crud():
    # create
    resp = client.post("/api/v1/vehicles/", json={"make": "Toyota", "model": "Corolla", "license_plate": "ABC123"})
    assert resp.status_code == 200
    data = resp.json()
    assert data["make"] == "Toyota" or data.get("make") == "Toyota"

    vid = data["id"]

    # get
    resp = client.get(f"/api/v1/vehicles/{vid}")
    assert resp.status_code == 200
    got = resp.json()
    assert got["id"] == vid

    # list
    resp = client.get("/api/v1/vehicles/")
    assert resp.status_code == 200
    assert isinstance(resp.json(), list)


def test_device_pairing():
    resp = client.post("/api/v1/devices/connect_camera", json={"device_identifier": "cam-001"})
    assert resp.status_code == 200
    data = resp.json()
    assert data.get("device_id") == "cam-001"
