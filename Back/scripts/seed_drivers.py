"""Simple script to seed a few fake drivers (Device rows) and some incidents.
Run from the Back folder:
    python .\scripts\seed_drivers.py
"""
import sys
import os
import json
from datetime import datetime, timedelta
import random

# ensure project root is on sys.path so imports like `from db import engine` work
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if ROOT not in sys.path:
        sys.path.insert(0, ROOT)

from sqlmodel import Session, select, SQLModel
from sqlalchemy import text
from db import engine
from models import Device, Incident, Event

SQLModel.metadata.create_all(engine)

sample_devices = [
    {
        "device_id": "dev_001",
        "config": {
            "name": "John Doe",
            "policy": "POL123456",
            "email": "john.doe@example.com",
            "category": "Adult",
            "vehicle": "Toyota Camry",
            "lastTrip": "2025-11-18T14:30:00Z",
            "miles": "12,450 mi",
        },
    },
    {
        "device_id": "dev_002",
        "config": {
            "name": "Jane Smith",
            "policy": "POL987654",
            "email": "jane.smith@example.com",
            "category": "Young Adult",
            "vehicle": "Honda Civic",
            "lastTrip": "2025-11-19T09:12:00Z",
            "miles": "8,230 mi",
        },
    },
    {
        "device_id": "dev_003",
        "config": {
            "name": "Ahmed Ali",
            "policy": "POL555000",
            "email": "ahmed.ali@example.com",
            "category": "Elderly",
            "vehicle": "Ford Transit",
            "lastTrip": "2025-11-17T18:00:00Z",
            "miles": "20,100 mi",
        },
    },
    {
        "device_id": "dev_004",
        "config": {
            "name": "Maria Garcia",
            "policy": "POL321123",
            "email": "maria.garcia@example.com",
            "category": "Adult",
            "vehicle": "Nissan Leaf",
            "lastTrip": "2025-11-19T07:45:00Z",
            "miles": "5,400 mi",
        },
    },
    {
        "device_id": "dev_005",
        "config": {
            "name": "Li Wei",
            "policy": "POL888777",
            "email": "li.wei@example.com",
            "category": "Young Adult",
            "vehicle": "Hyundai Kona",
            "lastTrip": "2025-11-18T22:10:00Z",
            "miles": "3,210 mi",
        },
    },
]

# Some sample incidents for a subset of devices to vary risk
def seed():
    created = []
    with Session(engine) as session:
        for d in sample_devices:
            q = select(Device).where(Device.device_id == d["device_id"])
            existing = session.exec(q).first()
            if existing:
                created.append((d["device_id"], "exists"))
                continue

            dev = Device(device_id=d["device_id"], config=json.dumps(d["config"]))
            session.add(dev)
            session.commit()
            session.refresh(dev)
            created.append((d["device_id"], "created"))

        # create some incidents for dev_001 and dev_003 and dev_005
        now = datetime.utcnow()
        incidents_to_add = []
        for device_id, severity_hint in [("dev_001", "high"), ("dev_003", "moderate"), ("dev_005", "low")]:
            count = random.randint(1, 4)
            for i in range(count):
                ts = now - timedelta(hours=random.randint(1, 240))
                score = random.uniform(20, 95) if severity_hint == "high" else (random.uniform(10, 60) if severity_hint == "moderate" else random.uniform(0, 40))
                severity = "high" if score > 70 else ("moderate" if score > 40 else "low")
                payload = {"reason": f"Simulated {severity} event", "meta": {"seed": True}, "telemetry": {"speed": random.randint(20, 90)}}
                inc = Incident(device_id=device_id, timestamp=ts, score=score, severity=severity, payload=json.dumps(payload))
                incidents_to_add.append(inc)

        if incidents_to_add:
            session.add_all(incidents_to_add)
            session.commit()

        # Add a few explicit incidents with reasons to exercise dashboard breakdown
        explicit = []
        reasons = [
            ("dev_001", "phone use detected", "high"),
            ("dev_002", "drowsiness detected", "moderate"),
            ("dev_003", "phone distraction", "high"),
            ("dev_004", "inattention / phone", "low"),
        ]
        for did, reason, severity in reasons:
            ts = now - timedelta(hours=random.randint(1, 48))
            score = 85.0 if severity == 'high' else (55.0 if severity == 'moderate' else 25.0)
            payload = {"reason": reason, "telemetry": {"speed": random.randint(30, 90)}, "driver_state": {"distracted": 0.8 if 'phone' in reason else 0, "eye_closed": 0.7 if 'drowsiness' in reason else 0}, "meta": {"seed": True}}
            inc = Incident(device_id=did, timestamp=ts, score=score, severity=severity, payload=json.dumps(payload))
            explicit.append(inc)

        if explicit:
            session.add_all(explicit)
            session.commit()

        # create sample telemetry events for each device to exercise rpm/braking/cornering
        events_to_add = []
        for d in sample_devices:
            # add several events per device
            for j in range(8):
                ts = now - timedelta(hours=random.randint(1, 240))
                # random telemetry values
                speed = random.randint(0, 100)
                rpm = random.randint(700, 4500)
                braking_g = round(random.uniform(0.0, 1.2), 3)
                cornering_g = round(random.uniform(0.0, 1.5), 3)
                driver_state = {
                    "eye_closed": random.choice([0, 0, 0, 0.6]),
                    "distracted": random.choice([0, 0, 0.4]),
                }
                metadata = {"seed": True}
                # occasionally mark night_time
                if random.random() < 0.25:
                    metadata["night_time"] = True

                payload = {
                    "telemetry": {
                        "speed": speed,
                        "rpm": rpm,
                        "braking_g": braking_g,
                        "cornering_g": cornering_g,
                    },
                    "driver_state": driver_state,
                    "metadata": metadata,
                }
                ev = Event(event_id=f"seed-{d['device_id']}-{j}-{random.randint(1000,9999)}", device_id=d["device_id"], timestamp=ts, payload=json.dumps(payload))
                events_to_add.append(ev)

        if events_to_add:
            session.add_all(events_to_add)
            session.commit()

        # Ensure the Incident.payload column can hold larger JSON blobs on MySQL
        try:
            # attempt to alter column to TEXT (no-op on sqlite)
            session.exec(text("ALTER TABLE incident MODIFY payload TEXT"))
            session.commit()
            print("Ensured Incident.payload is TEXT (or ALTER executed).")
        except Exception:
            # ignore failures (e.g., sqlite or insufficient privileges)
            session.rollback()

        # create some accident incidents to exercise the reports endpoints
        accidents = []
        accident_targets = [d["device_id"] for d in sample_devices[:4]]
        for idx, did in enumerate(accident_targets):
            ts = now - timedelta(hours=random.randint(1, 240))
            payload = {
                "reason": "Simulated collision - seed",
                "location": f"Seed Ave & {100+idx}th St",
                "weather": random.choice(["Clear", "Light Rain", "Foggy"]),
                "impact_force": round(random.uniform(1.8, 3.5), 2),
                "posted_speed_limit": random.choice([30, 35, 40]),
                "telemetry": {
                    "speed": random.randint(30, 60),
                    "rpm": random.randint(2000, 4200),
                    "braking_g": round(random.uniform(0.6, 1.2), 2),
                    "cornering_g": round(random.uniform(0.7, 1.3), 2),
                },
                "events": [
                    {"icon": "route", "title": "Trip Start", "subtitle": "Trip started", "timeLabel": "-12 min"},
                    {"icon": "speed", "title": "Speed Alert", "subtitle": "Speed exceeded limit briefly", "timeLabel": "-2 min", "tone": "warn"},
                    {"icon": "emergency", "title": "Collision", "subtitle": "Impact detected", "timeLabel": "0 min", "tone": "alert"}
                ],
                "driver_state": {"distracted": random.choice([0, 0.7]), "eye_closed": random.choice([0, 0.6])},
                "metadata": {"seed": True, "source": "seed_drivers"},
                "generated_at": datetime.utcnow().isoformat(),
            }
            score = random.uniform(70, 98)
            inc = Incident(device_id=did, timestamp=ts, score=score, severity='high', payload=json.dumps(payload))
            accidents.append(inc)

        # add a phone-related accident to ensure breakdowns include phone use
        phone_payload = {
            "reason": "Phone use detected; collision",
            "location": "Main St & Phone Ln",
            "weather": "Clear",
            "impact_force": 3.2,
            "posted_speed_limit": 35,
            "telemetry": {"speed": 50, "rpm": 3400, "braking_g": 1.1, "cornering_g": 1.2},
            "events": [{"icon": "phone_iphone", "title": "Phone Interaction", "subtitle": "Driver interacting with device", "timeLabel": "-1 min", "tone": "warn"}, {"icon": "emergency", "title": "Collision", "subtitle": "Impact recorded", "timeLabel": "0 min", "tone": "alert"}],
            "driver_state": {"distracted": 0.9, "eye_closed": 0},
            "metadata": {"seed": True, "source": "seed_drivers"},
            "generated_at": datetime.utcnow().isoformat(),
        }
        # attach to first device
        if sample_devices:
            phone_inc = Incident(device_id=sample_devices[0]["device_id"], timestamp=datetime.utcnow(), score=95.0, severity='high', payload=json.dumps(phone_payload))
            accidents.append(phone_inc)

        if accidents:
            session.add_all(accidents)
            session.commit()

    # print summary
    print("Seed summary:")
    for d in created:
        print(f" - {d[0]}: {d[1]}")

if __name__ == '__main__':
    seed()
    print("Done.")
