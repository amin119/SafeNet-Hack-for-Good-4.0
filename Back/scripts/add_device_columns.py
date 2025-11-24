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

def ensure_column(table: str, column: str, definition: str):
    with conn.cursor() as cur:
        cur.execute("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=%s AND table_name=%s", (db, table))
        exists = cur.fetchone()[0]
        if not exists:
            print(f"Table '{table}' does not exist in database; skipping")
            return
        cur.execute("SELECT COUNT(*) FROM information_schema.columns WHERE table_schema=%s AND table_name=%s AND column_name=%s", (db, table, column))
        col_exists = cur.fetchone()[0]
        if col_exists:
            print(f"Column '{column}' already exists on table '{table}', skipping")
            return
        stmt = f"ALTER TABLE `{table}` ADD COLUMN `{column}` {definition};"
        try:
            print(f"Executing: {stmt}")
            cur.execute(stmt)
            print(f"Added {column} to {table}")
        except Exception as e:
            print(f"Failed to add {column} on {table}: {e}")

if __name__ == '__main__':
    # Add device_type (nullable varchar) to device table if missing
    ensure_column('device', 'device_type', "VARCHAR(64) NULL")
    # Add device.name (nullable varchar) to device table if missing
    ensure_column('device', 'name', "VARCHAR(128) NULL")
    # Add device.added_at (nullable datetime) to device table if missing
    ensure_column('device', 'added_at', "DATETIME NULL")
    print('Done.')
