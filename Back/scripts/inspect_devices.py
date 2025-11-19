"""
Print Device rows to help debug why Drivers don't show in the Dashboard.
Run from the `Back` folder:

powershell
python .\scripts\inspect_devices.py

"""
import os
import sys

# Ensure project root is on sys.path so `import db` and `import models` work
_THIS_DIR = os.path.dirname(__file__)
_PROJECT_ROOT = os.path.dirname(_THIS_DIR)
if _PROJECT_ROOT not in sys.path:
    sys.path.insert(0, _PROJECT_ROOT)

from sqlmodel import select, Session
from db import engine
from models import Device
import json
with Session(engine) as s:
    q = select(Device)
    devices = s.exec(q).all()
    print(f"Found {len(devices)} device(s) in the DB")
    for d in devices[:50]:
        try:
            cfg = json.loads(d.config) if d.config else {}
        except Exception:
            cfg = {}
        print(f"device_id={d.device_id}, name={cfg.get('name')}, email={cfg.get('email')}, vehicle={cfg.get('vehicle')}")
