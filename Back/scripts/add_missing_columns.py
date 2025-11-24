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
user = parsed.username
password = parsed.password
host = parsed.hostname or "localhost"
port = parsed.port or 3306
db = parsed.path.lstrip('/')

conn = pymysql.connect(host=host, user=user, password=password, database=db, port=port, autocommit=True)

# Tables and columns to ensure exist (column definition is the SQL snippet after column name)
targets = {
    'device': {'user_id': 'INT NULL'},
    'vehicle': {'user_id': 'INT NULL'},
    'privacysettings': {'user_id': 'INT NULL'},
    'alertcustomization': {'user_id': 'INT NULL'},
    'drivingsession': {'user_id': 'INT NULL'},
    'notificationlog': {'user_id': 'INT NULL'},
    'passwordresettoken': {'user_id': 'INT NULL'},
    'user': {
        'emergency_contact': 'TEXT NULL',
        'emergency_contact_name': 'VARCHAR(255) NULL',
        'emergency_number': 'VARCHAR(255) NULL',
        'birth_date': 'DATETIME NULL',
        'medical_diabetes': 'BOOLEAN NOT NULL DEFAULT 0',
        'medical_severe_allergies': 'BOOLEAN NOT NULL DEFAULT 0',
        'medical_epilepsy': 'BOOLEAN NOT NULL DEFAULT 0',
        'medical_other': 'TEXT NULL',
        'medical_status': 'TEXT NULL',
        'share_anonymous_location': 'BOOLEAN NOT NULL DEFAULT 0',
        'share_anonymous_crash': 'BOOLEAN NOT NULL DEFAULT 0',
        'car_make': 'VARCHAR(255) NULL',
        'car_model': 'VARCHAR(255) NULL',
        'car_year': 'INT NULL',
        'license_plate': 'VARCHAR(255) NULL',
        'car_color': 'VARCHAR(255) NULL'
    }
}

with conn.cursor() as cur:
    for table, cols in targets.items():
        # check if table exists
        cur.execute("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=%s AND table_name=%s", (db, table))
        exists = cur.fetchone()[0]
        if not exists:
            print(f"Table '{table}' does not exist in database; skipping")
            continue
        for col, definition in cols.items():
            cur.execute("SELECT COUNT(*) FROM information_schema.columns WHERE table_schema=%s AND table_name=%s AND column_name=%s", (db, table, col))
            col_exists = cur.fetchone()[0]
            if col_exists:
                print(f"Column '{col}' already exists on table '{table}', skipping")
                continue
            stmt = f"ALTER TABLE `{table}` ADD COLUMN `{col}` {definition};"
            try:
                print(f"Executing: {stmt}")
                cur.execute(stmt)
            except Exception as e:
                print(f"Failed to add {col} on {table}: {e}")

print("Done.")
