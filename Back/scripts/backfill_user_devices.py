"""
Backfill script: create Device rows for existing User rows that don't already
have an associated Device. This lets previously-registered users appear in
the Drivers list.

Usage from Back folder (with virtualenv activated):

powershell
python .\scripts\backfill_user_devices.py --db-url "mysql+pymysql://user:pass@host:3306/dbname"

If `--db-url` is omitted the script uses the `DATABASE_URL` env var read by
`Back/db.py` (same behavior as other scripts).
"""
import argparse
import json
import os
import sys

# Ensure project root is on sys.path so `import db` and `import models` work
_THIS_DIR = os.path.dirname(__file__)
_PROJECT_ROOT = os.path.dirname(_THIS_DIR)
if _PROJECT_ROOT not in sys.path:
    sys.path.insert(0, _PROJECT_ROOT)




def backfill(session):
    # import models lazily so DB/engine can be configured before importing
    from models import User, Device
    from sqlmodel import select
    users = session.exec(select(User)).all()
    created = 0
    for u in users:
        # find a device that already references this user's email in config
        found = False
        for d in session.exec(select(Device)).all():
            try:
                cfg = json.loads(d.config) if d.config else {}
            except Exception:
                cfg = {}
            if cfg.get("email") and cfg.get("email") == u.email:
                found = True
                break
        if found:
            continue

        device_id = f"user-{u.id}"
        vehicle = None
        if getattr(u, 'car_mark', None) or getattr(u, 'car_model', None) or getattr(u, 'license_plate', None):
            parts = [p for p in (getattr(u, 'car_mark', None), getattr(u, 'car_model', None)) if p]
            vehicle = " ".join(parts)
            if getattr(u, 'license_plate', None):
                vehicle = f"{vehicle} ({u.license_plate})" if vehicle else f"{u.license_plate}"

        cfg = {
            "name": u.full_name or u.email,
            "email": u.email,
            "vehicle": vehicle or "",
        }
        d = Device(device_id=device_id, config=json.dumps(cfg))
        session.add(d)
        created += 1

    if created:
        session.commit()
    return created


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--db-url', help='Optional SQLAlchemy DB url to override env')
    args = parser.parse_args()

    # If a DB URL override is provided, set it before importing db so the
    # module-level `engine` will be created from the correct URL (same pattern
    # used by `scripts/seed_admin.py`).
    if args.db_url:
        os.environ['DATABASE_URL'] = args.db_url

    # Import DB engine and SQLModel Session now that DATABASE_URL is set
    from sqlmodel import Session
    from db import engine

    with Session(engine) as s:
        c = backfill(s)
        print(f"Created {c} device(s) for users without devices.")
