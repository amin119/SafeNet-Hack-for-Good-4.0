from dotenv import load_dotenv
import os
import pymysql
from urllib.parse import urlparse

load_dotenv()
DATABASE_URL = os.getenv("DATABASE_URL")

if not DATABASE_URL:
    print("DATABASE_URL not set in .env")
    raise SystemExit(1)

parsed = urlparse(DATABASE_URL)
conn = pymysql.connect(
    host=parsed.hostname or "localhost",
    user=parsed.username,
    password=parsed.password,
    database=parsed.path.lstrip('/'),
    port=parsed.port or 3306
)

required_columns = [
    'medical_status', 'share_anonymous_location', 'share_anonymous_crash',
    'car_make', 'car_model', 'car_year', 'license_plate', 'car_color'
]

with conn.cursor() as cur:
    cur.execute("SELECT column_name FROM information_schema.columns WHERE table_schema=%s AND table_name='user'", (parsed.path.lstrip('/'),))
    existing_columns = [row[0] for row in cur.fetchall()]

print("Existing columns in user table:", existing_columns)

missing = [col for col in required_columns if col not in existing_columns]

if missing:
    print(f"MISSING columns: {missing}")
else:
    print("All required columns are present.")
