"""Add missing User columns to an existing database table.

This script checks for the presence of the new columns added to the `User`
model and issues `ALTER TABLE` statements to add any that are missing. Use
when you've updated the SQLModel `User` model but your MySQL table doesn't
yet include the new fields.

Usage (PowerShell):
  cd Back
  python .\scripts\add_user_columns.py

To target a specific database URL (e.g. MySQL), pass `--db-url`:
  python .\scripts\add_user_columns.py --db-url "mysql+pymysql://user:pass@host:3306/dbname"
"""

import argparse
import os
import sys

_THIS_DIR = os.path.dirname(__file__)
_PROJECT_ROOT = os.path.dirname(_THIS_DIR)
if _PROJECT_ROOT not in sys.path:
    sys.path.insert(0, _PROJECT_ROOT)


def parse_args():
    p = argparse.ArgumentParser()
    p.add_argument('--db-url', dest='db_url', default=None, help='Optional DATABASE_URL (overrides .env)')
    return p.parse_args()


def main():
    args = parse_args()
    if args.db_url:
        os.environ['DATABASE_URL'] = args.db_url

    from db import engine
    from sqlalchemy import text

    # Columns we want to ensure exist on `user` table: name -> SQL fragment
    desired = {
        'car_mark': 'VARCHAR(255) DEFAULT NULL',
        'car_model': 'VARCHAR(255) DEFAULT NULL',
        'license_plate': 'VARCHAR(64) DEFAULT NULL',
        'share_anonymous_location': "TINYINT(1) DEFAULT 0",
        'share_anonymous_crash': "TINYINT(1) DEFAULT 0",
    }

    with engine.connect() as conn:
        # Detect database name for information_schema query if possible
        database_name = None
        try:
            res = conn.execute(text('SELECT DATABASE()'))
            database_name = res.scalar()
        except Exception:
            database_name = None

        missing = []
        for col in desired:
            if database_name:
                q = text("SELECT COUNT(*) FROM information_schema.columns WHERE table_schema=:db AND table_name='user' AND column_name=:col")
                exists = conn.execute(q, {'db': database_name, 'col': col}).scalar()
            else:
                # Fallback: try DESCRIBE user
                try:
                    r = conn.execute(text('DESCRIBE `user`'))
                    cols = [row[0] for row in r]
                    exists = 1 if col in cols else 0
                except Exception:
                    exists = 0

            if not exists:
                missing.append(col)

        if not missing:
            print('No missing columns detected. Nothing to do.')
            return

        print('Missing columns detected:', ', '.join(missing))
        for col in missing:
            ddl = f"ALTER TABLE `user` ADD COLUMN `{col}` {desired[col]};"
            print('Executing:', ddl)
            conn.execute(text(ddl))
        print('Done. If your application is running, restart it to pick up new schema behaviours.')


if __name__ == '__main__':
    main()
