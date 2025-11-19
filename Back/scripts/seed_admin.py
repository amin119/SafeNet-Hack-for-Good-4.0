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

    def find_user_by_email(session: Session, email: str):
        q = select(User).where(User.email == email)
        return session.exec(q).first()

    def create_admin(email: str, password: str, full_name: str = None, force: bool = False):
        ensure_tables()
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
