from fastapi.testclient import TestClient
from main import app
import time

client = TestClient(app)


def test_sessions_start_stop_and_v2x_notifications():
    # start session
    resp = client.post("/api/v1/sessions/start", json={"user_id": 1, "vehicle_id": None, "device_id": "dev-1"})
    assert resp.status_code == 200
    data = resp.json()
    assert data.get("status") == "started"
    sid = data.get("session_id")

    # broadcast a v2x threat
    v2 = client.post("/api/v1/v2x/threat_broadcast", json={"user_id": 1, "device_id": "dev-1", "type": "accident", "payload": {"severity": "high"}})
    assert v2.status_code == 200
    vid = v2.json().get("id")

    # receive threat
    r = client.post("/api/v1/v2x/receive_threat", json={"user_id": 1, "device_id": "dev-1", "type": "accident"})
    assert r.status_code == 200

    # list notifications
    n = client.get("/api/v1/notifications/history", params={"user_id": 1})
    assert n.status_code == 200
    items = n.json()
    assert isinstance(items, list)

    # mark the first one read if present
    if items:
        nid = items[0]["id"]
        m = client.put(f"/api/v1/notifications/{nid}/read")
        assert m.status_code == 200

    # stop session
    stop = client.post("/api/v1/sessions/stop", json={"session_id": sid, "distance_meters": 123.4, "events_count": 10})
    assert stop.status_code == 200
    assert stop.json().get("status") == "stopped"
