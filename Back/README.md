# Prototype Backend - FastAPI

Small prototype backend for the driving/driver risk system. Provides simple endpoints to receive events and snapshots, compute a risk score with a tiny rules engine, and store incidents in a local SQLite database. Thumbnails are stored in the local `storage/` folder (simulates S3).

Run (from project folder):

```powershell
python -m venv .venv; .\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Database (MySQL) setup
----------------------
To use MySQL instead of the default local SQLite, set the `DATABASE_URL` environment variable to a valid SQLAlchemy URL using the PyMySQL dialect, for example:

```powershell
$env:DATABASE_URL = 'mysql+pymysql://myuser:mypassword@localhost:3306/safenet_db'
python -m venv .venv; .\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Create a database and a user (example using the `mysql` CLI). Run as a MySQL user with privileges (e.g. root):

```powershell
# Windows PowerShell example - you will be prompted for the root password
mysql -u root -p -e "CREATE DATABASE safenet_db; CREATE USER 'myuser'@'localhost' IDENTIFIED BY 'mypassword'; GRANT ALL PRIVILEGES ON safenet_db.* TO 'myuser'@'localhost'; FLUSH PRIVILEGES;"
```

If you prefer to keep environment variables in a file for local development, create a `.env` file in `Back/`:

```
DATABASE_URL=mysql+pymysql://myuser:mypassword@localhost:3306/safenet_db
```

The app will load `.env` automatically using `python-dotenv` when starting. If you have a Postgres URL instead, the helper will accept that too.

Endpoints:
- `POST /api/v1/events` — JSON event payload (device_id, timestamp, driver_state, telemetry, location). Returns computed risk and incident id if created.
- `POST /api/v1/snapshots` — multipart upload for small thumbnails (file field `file`, form fields `device_id`, `timestamp`).
- `GET /api/v1/incidents` — query incidents (from, to, severity).
- `POST /api/v1/devices/{id}/config` — update device config (JSON).
- `POST /api/v1/alerts/ack` — acknowledge alerts.
 - `POST /api/v1/vehicles/` — create a vehicle (body: make, model, license_plate). License plates are encrypted at rest when `FERNET_KEY` is set and `cryptography` is installed; otherwise they are stored plaintext (not recommended).
 - `GET /api/v1/vehicles/` — list vehicles (optionally filter by `user_id`).
 - `GET /api/v1/vehicles/{id}` — get vehicle details (license_plate returned decrypted when possible).
 - `PUT /api/v1/vehicles/{id}` — update vehicle (make, model, license_plate).
 - `DELETE /api/v1/vehicles/{id}` — delete vehicle.
 - `POST /api/v1/devices/` — register a connected device (device_id, user_id, vehicle_id, name, device_type).
 - `GET /api/v1/devices/` — list connected devices (optional `user_id` or `vehicle_id` filters).
 - `POST /api/v1/devices/connect_camera` — simple camera pairing endpoint (body: `device_identifier`). Returns paired/updated status.
 - `DELETE /api/v1/devices/{id}` — remove connected device.

Example event payload:

```json
{
  "device_id": "device-123",
  "timestamp": "2025-11-16T12:34:56Z",
  "driver_state": {"eye_closed": 0.6, "distracted": 0.2},
  "vehicle_model_score": 20,
  "telemetry": {"speed": 95, "acceleration": 2.3},
  "location": {"lat": 48.8566, "lon": 2.3522}
}
```

This is a minimal prototype to iterate quickly. Next steps: add Redis queue, Postgres persistence, S3 integration, authentication and a more advanced rules engine.
