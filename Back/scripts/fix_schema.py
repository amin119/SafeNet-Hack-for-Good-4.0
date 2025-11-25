#!/usr/bin/env python3
"""
Small utility to inspect and apply missing schema changes required by the app.

Behavior:
- Reads `DATABASE_URL` from ../.env (SQLAlchemy URL, e.g. mysql+pymysql://user:pass@host:3306/db)
- Connects to the DB and checks for presence of key columns used by seed scripts.
- If missing, applies ALTER TABLE statements (idempotent checks) to add them.
- Optionally creates a SQL dump backup if `mysqldump` is available on PATH.

Run: python scripts/fix_schema.py

Note: review the ALTER statements in this file before running in production.
"""
import os
import subprocess
import sys
from urllib.parse import urlparse

from sqlalchemy import create_engine, text


def load_env(env_path=os.path.join(os.path.dirname(__file__), '..', '.env')):
    vals = {}
    try:
        with open(env_path, 'r', encoding='utf-8') as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith('#'):
                    continue
                if '=' in line:
                    k, v = line.split('=', 1)
                    vals[k.strip()] = v.strip()
    except FileNotFoundError:
        print(f"WARN: .env not found at {env_path}, will try env vars")
    return vals


def maybe_backup(db_url):
    # Only attempt mysqldump for mysql urls
    if not db_url.startswith('mysql'):
        print('Skipping dump: not a MySQL URL')
        return
    # parse DB for filename
    parsed = urlparse(db_url.replace('mysql+pymysql://', 'mysql://'))
    db_name = parsed.path.lstrip('/')
    dump_file = os.path.abspath(os.path.join(os.path.dirname(__file__), f'../backups/{db_name}_backup.sql'))
    os.makedirs(os.path.dirname(dump_file), exist_ok=True)
    # try to find mysqldump
    if shutil_which('mysqldump') is None:
        print('mysqldump not found on PATH, skipping SQL dump backup')
        return
    # build credentials for command
    # NOTE: for safety we use the DATABASE_URL parsing rather than trusting env vars
    # This will call mysqldump with user/password in the command; ensure you trust local env
    user = parsed.username or ''
    password = parsed.password or ''
    host = parsed.hostname or 'localhost'
    port = parsed.port or 3306
    cmd = [
        'mysqldump',
        f'-u{user}',
        f'-p{password}',
        f'-h{host}',
        f'-P{port}',
        db_name,
    ]
    print('Running mysqldump to', dump_file)
    with open(dump_file, 'wb') as out:
        p = subprocess.run(cmd, stdout=out, stderr=subprocess.PIPE)
        if p.returncode != 0:
            print('mysqldump failed:', p.stderr.decode('utf-8', errors='ignore'))
        else:
            print('Database dump written to', dump_file)


def shutil_which(cmd):
    # small wrapper to avoid importing shutil at top-level in case env oddities
    try:
        import shutil
        return shutil.which(cmd)
    except Exception:
        return None


def column_exists(conn, table, column):
    sql = text("SELECT COUNT(*) as c FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :table AND COLUMN_NAME = :col")
    r = conn.execute(sql, {'table': table, 'col': column}).fetchone()
    return int(r['c']) > 0


def run_alters(conn):
    # Define required columns per table
    alters = {
        'event': [
            "ALTER TABLE `event` ADD COLUMN `driver_id` VARCHAR(255) NULL",
            "ALTER TABLE `event` ADD COLUMN `category` VARCHAR(255) NULL",
            "ALTER TABLE `event` ADD COLUMN `sub_category` VARCHAR(255) NULL",
        ],
        'incident': [
            "ALTER TABLE `incident` ADD COLUMN `driver_id` VARCHAR(255) NULL",
            "ALTER TABLE `incident` ADD COLUMN `category` VARCHAR(255) NULL",
            "ALTER TABLE `incident` ADD COLUMN `sub_category` VARCHAR(255) NULL",
        ],
        # example: ensure user has vehicle fields (many of these were already added earlier)
        'user': [
            "ALTER TABLE `user` ADD COLUMN `car_make` VARCHAR(255) NULL",
            "ALTER TABLE `user` ADD COLUMN `car_model` VARCHAR(255) NULL",
            "ALTER TABLE `user` ADD COLUMN `car_year` INT NULL",
            "ALTER TABLE `user` ADD COLUMN `license_plate` VARCHAR(255) NULL",
            "ALTER TABLE `user` ADD COLUMN `car_color` VARCHAR(255) NULL",
            # Medical / emergency fields referenced by the API
            "ALTER TABLE `user` ADD COLUMN `medical_status` VARCHAR(255) NULL",
            "ALTER TABLE `user` ADD COLUMN `emergency_contact` VARCHAR(255) NULL",
            "ALTER TABLE `user` ADD COLUMN `share_anonymous_location` TINYINT(1) DEFAULT 0",
            "ALTER TABLE `user` ADD COLUMN `share_anonymous_crash` TINYINT(1) DEFAULT 0",
            "ALTER TABLE `user` ADD COLUMN `emergency_contact_name` VARCHAR(255) NULL",
            "ALTER TABLE `user` ADD COLUMN `emergency_number` VARCHAR(50) NULL",
            "ALTER TABLE `user` ADD COLUMN `birth_date` DATE NULL",
            "ALTER TABLE `user` ADD COLUMN `medical_diabetes` TINYINT(1) DEFAULT 0",
            "ALTER TABLE `user` ADD COLUMN `medical_severe_allergies` TINYINT(1) DEFAULT 0",
            "ALTER TABLE `user` ADD COLUMN `medical_epilepsy` TINYINT(1) DEFAULT 0",
            "ALTER TABLE `user` ADD COLUMN `medical_other` VARCHAR(512) NULL",
        ],
    }

    for table, stmts in alters.items():
        for stmt in stmts:
            # naive parse of column name from ALTER string
            try:
                col = stmt.split('ADD COLUMN')[1].strip().split()[0].strip('` ')
            except Exception:
                col = None
            if col and column_exists(conn, table, col):
                print(f"Column '{col}' already exists on table '{table}', skipping")
                continue
            print('Executing:', stmt)
            try:
                conn.execute(text(stmt))
            except Exception as e:
                print('Failed to execute:', e)


def main():
    env = load_env()
    db_url = env.get('DATABASE_URL') or os.environ.get('DATABASE_URL')
    if not db_url:
        print('DATABASE_URL not found in .env or environment')
        sys.exit(1)

    # optional backup
    maybe_backup(db_url)

    print('Connecting to DB...')
    engine = create_engine(db_url)
    with engine.begin() as conn:
        run_alters(conn)

    print('Schema fix complete.')


if __name__ == '__main__':
    main()
