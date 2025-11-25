"""Seed an admin user into the database.

This script accepts an optional `--db-url` argument to target a specific database
connection (useful for MySQL). If provided it will be set as the `DATABASE_URL`
env var before importing the app `db` module.

Usage (PowerShell):

  cd Back
  python scripts/seed_admin.py --email admin@example.com --password secret --db-url "mysql+pymysql://user:pass@host:3306/dbname"

If the user already exists, use `--force` to promote them to admin and update the password.
"""

import argparse
import os
import sys
from datetime import datetime

# Ensure the project root (parent of this scripts directory) is on sys.path so
# imports like `import db` and `import models` work when running this script
# directly from the `Back/scripts` directory.
_THIS_DIR = os.path.dirname(__file__)
_PROJECT_ROOT = os.path.dirname(_THIS_DIR)
if _PROJECT_ROOT not in sys.path:
    sys.path.insert(0, _PROJECT_ROOT)


def parse_args():
    p = argparse.ArgumentParser()
    p.add_argument('--email', required=True)
    p.add_argument('--password', required=True)
    p.add_argument('--full-name', dest='full_name', default='Administrator')
    p.add_argument('--force', action='store_true', help='Promote existing user to admin')
    p.add_argument('--db-url', dest='db_url', default=None, help='Optional DATABASE_URL (overrides .env)')
    return p.parse_args()


def main():
    args = parse_args()

    # If user passed a DB URL, set it before importing our db module
    if args.db_url:
        os.environ['DATABASE_URL'] = args.db_url

    # Import app modules after DATABASE_URL may be set
    from sqlmodel import Session, select, SQLModel
    from db import engine
    from models import User
    try:
        import auth
    except ModuleNotFoundError as e:
        pkg = e.name
        print(f"Missing dependency: {pkg}.\nPlease install project requirements before running this script.")
        print("From the Back folder run:\n    pip install -r requirements.txt\n")
        raise

    def ensure_tables():
        SQLModel.metadata.create_all(engine)

    def ensure_user_columns_sqlite():
        """Run lightweight ALTER TABLE additions for sqlite to ensure the
        `user` table has newer columns that some scripts/queries expect.
        This mirrors the runtime migration in main.py so this seed script can
        run standalone against the local sqlite DB.
        """
        try:
            from sqlalchemy import text
            with engine.connect() as conn:
                if engine.dialect.name == 'sqlite':
                    res = conn.execute(text("PRAGMA table_info('user')")).all()
                    existing_cols = {r[1] for r in res}
                    needed = {
                        'car_make': "TEXT",
                        'car_model': "TEXT",
                        'car_year': "INTEGER",
                        'license_plate': "TEXT",
                        'car_color': "TEXT",
                        'share_anonymous_location': "BOOLEAN",
                        'share_anonymous_crash': "BOOLEAN",
                        'full_name': "TEXT",
                        'birth_date': "TEXT",
                        'emergency_contact_name': "TEXT",
                        'emergency_number': "TEXT",
                        'medical_diabetes': "BOOLEAN",
                        'medical_severe_allergies': "BOOLEAN",
                        'medical_epilepsy': "BOOLEAN",
                        'medical_other': "TEXT",
                        'medical_status': "TEXT",
                        'emergency_contact': "TEXT",
                        'avatar_path': "TEXT",
                    }
                    for col, coltype in needed.items():
                        if col not in existing_cols:
                            try:
                                conn.execute(text(f"ALTER TABLE user ADD COLUMN {col} {coltype}"))
                                print(f"[MIGRATE] Added column user.{col}")
                            except Exception as _e:
                                print(f"[MIGRATE] Failed to add column {col}: {_e}")
        except Exception as _e:
            print(f"[MIGRATE] Migration check skipped: {_e}")

    def find_user_by_email(session: Session, email: str):
        q = select(User).where(User.email == email)
        return session.exec(q).first()

    def create_admin(email: str, password: str, full_name: str = None, force: bool = False):
        ensure_tables()
        # When running this script standalone against the local sqlite DB we
        # may be missing newer columns; add them so queries that select those
        # columns won't fail (mirrors main.py migration behavior).
        ensure_user_columns_sqlite()
        with Session(engine) as session:
            existing = find_user_by_email(session, email)
            if existing:
                print(f"User with email '{email}' already exists.")
                if existing.is_admin:
                    print("User is already an admin. No changes made.")
                    return
                if not force:
                    print("Use --force to promote existing user to admin.")
                    return
                existing.hashed_password = auth.get_password_hash(password)
                existing.is_admin = True
                existing.full_name = full_name or existing.full_name
                existing.created_at = existing.created_at or datetime.utcnow()
                session.add(existing)
                session.commit()
                print(f"User '{email}' promoted to admin (forced).")
                return

            hashed = auth.get_password_hash(password)
            u = User(email=email, full_name=full_name, hashed_password=hashed, is_admin=True, created_at=datetime.utcnow())
            session.add(u)
            session.commit()
            print(f"Admin user '{email}' created.")

    create_admin(args.email.lower().strip(), args.password, args.full_name, force=args.force)


if __name__ == '__main__':
    main()
