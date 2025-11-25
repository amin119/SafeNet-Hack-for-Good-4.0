#!/usr/bin/env python3
"""Ensure `device` table has last_latitude, last_longitude, last_seen_at columns.

Run this with the project's virtualenv active so it uses the same DB settings as the app.

Example:
  & .\Back\.venv\Scripts\Activate.ps1
  python .\Back\scripts\ensure_device_columns.py
"""
from sqlalchemy import text
import sys
from pathlib import Path

# Ensure the project's root (Back/) is on sys.path so we can import local modules like `db`.
proj_root = str(Path(__file__).resolve().parents[1])
if proj_root not in sys.path:
    sys.path.insert(0, proj_root)

from db import engine


def has_column(conn, col_name: str, table_name: str = 'device') -> bool:
    q = text("""
        SELECT COUNT(*) as cnt
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = :table
          AND COLUMN_NAME = :col
    """)
    r = conn.execute(q, {"col": col_name, "table": table_name}).scalar()
    return bool(r)


def main():
    try:
        with engine.connect() as conn:
            need = []
            if not has_column(conn, 'last_latitude'):
                need.append("ADD COLUMN last_latitude DOUBLE NULL")
            if not has_column(conn, 'last_longitude'):
                need.append("ADD COLUMN last_longitude DOUBLE NULL")
            if not has_column(conn, 'last_seen_at'):
                need.append("ADD COLUMN last_seen_at DATETIME NULL")

            # Also ensure event table has columns present in Event model
            # Ensure event table has required columns from Event model
            event_columns = {
                'location': "VARCHAR(255) NULL",
                'thumbnail_path': "VARCHAR(255) NULL",
                'latitude': "DOUBLE NULL",
                'longitude': "DOUBLE NULL",
                'geohash': "VARCHAR(64) NULL",
                'timestamp': "DATETIME NULL",
                'payload': "TEXT NULL",
                'event_id': "VARCHAR(64) NULL",
                'driver_id': "VARCHAR(64) NULL",
                'category': "VARCHAR(64) NULL",
                'sub_category': "VARCHAR(64) NULL",
            }

            missing_event_cols = []
            for col, coldef in event_columns.items():
                if not has_column(conn, col, table_name='event'):
                    missing_event_cols.append(f"ADD COLUMN {col} {coldef}")

            if missing_event_cols:
                alter_event_sql = "ALTER TABLE event " + ", ".join(missing_event_cols)
                print("Applying to event table:", alter_event_sql)
                try:
                    with engine.begin() as tr:
                        tr.execute(text(alter_event_sql))
                except Exception as ee:
                    print("Warning: failed to alter event table:", ee)

            if not need:
                print("All columns already present on `device` table.")
                return 0

            alter_sql = "ALTER TABLE device " + ", ".join(need)
            print("Applying:", alter_sql)
            with engine.begin() as tr:
                tr.execute(text(alter_sql))

            print("Successfully applied schema changes.")
            return 0
    except Exception as e:
        print("Error while applying schema changes:", e, file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())
