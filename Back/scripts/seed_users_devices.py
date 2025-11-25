"""Seed script to create test users and devices using the current database schema.
Run from the Back folder:
    python .\scripts\seed_users_devices.py
"""
import sys
import os
import json
from datetime import datetime
import random
import secrets

# ensure project root is on sys.path so imports like `from db import engine` work
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from sqlmodel import Session, select, SQLModel
from db import engine
from models import User, Device
from auth import get_password_hash

SQLModel.metadata.create_all(engine)

# Sample user data with medical and vehicle information
sample_users = [
    {
        "email": "john.doe@example.com",
        "password": "password123",
        "full_name": "John Doe",
        "car_make": "Toyota",
        "car_model": "Camry",
        "car_year": 2022,
        "license_plate": "ABC123",
        "car_color": "Blue",
        "medical_status": "diabetes,high tension",
        "emergency_contact": json.dumps({
            "name": "Jane Doe",
            "phone": "555-0101",
            "relation": "spouse"
        }),
        "share_anonymous_location": True,
        "share_anonymous_crash": True,
    },
    {
        "email": "jane.smith@example.com",
        "password": "password123",
        "full_name": "Jane Smith",
        "car_make": "Honda",
        "car_model": "Civic",
        "car_year": 2021,
        "license_plate": "XYZ789",
        "car_color": "White",
        "medical_status": "asthma",
        "emergency_contact": json.dumps({
            "name": "Robert Smith",
            "phone": "555-0102",
            "relation": "brother"
        }),
        "share_anonymous_location": True,
        "share_anonymous_crash": False,
    },
    {
        "email": "ahmed.ali@example.com",
        "password": "password123",
        "full_name": "Ahmed Ali",
        "car_make": "Ford",
        "car_model": "Transit",
        "car_year": 2020,
        "license_plate": "FRD456",
        "car_color": "Silver",
        "medical_status": "heart disease",
        "emergency_contact": json.dumps({
            "name": "Fatima Ali",
            "phone": "555-0103",
            "relation": "sister"
        }),
        "share_anonymous_location": False,
        "share_anonymous_crash": True,
    },
    {
        "email": "maria.garcia@example.com",
        "password": "password123",
        "full_name": "Maria Garcia",
        "car_make": "Nissan",
        "car_model": "Leaf",
        "car_year": 2023,
        "license_plate": "NIS001",
        "car_color": "Red",
        "medical_status": "",
        "emergency_contact": json.dumps({
            "name": "Carlos Garcia",
            "phone": "555-0104",
            "relation": "husband"
        }),
        "share_anonymous_location": True,
        "share_anonymous_crash": True,
    },
    {
        "email": "li.wei@example.com",
        "password": "password123",
        "full_name": "Li Wei",
        "car_make": "Hyundai",
        "car_model": "Kona",
        "car_year": 2021,
        "license_plate": "HYD888",
        "car_color": "Black",
        "medical_status": "high tension,epilepsy",
        "emergency_contact": json.dumps({
            "name": "Wei Chen",
            "phone": "555-0105",
            "relation": "parent"
        }),
        "share_anonymous_location": False,
        "share_anonymous_crash": False,
    },
    {
        "email": "sarah.johnson@example.com",
        "password": "password123",
        "full_name": "Sarah Johnson",
        "car_make": "BMW",
        "car_model": "3 Series",
        "car_year": 2022,
        "license_plate": "BMW999",
        "car_color": "Gray",
        "medical_status": "diabetes",
        "emergency_contact": json.dumps({
            "name": "Michael Johnson",
            "phone": "555-0106",
            "relation": "son"
        }),
        "share_anonymous_location": True,
        "share_anonymous_crash": True,
    },
    {
        "email": "david.kumar@example.com",
        "password": "password123",
        "full_name": "David Kumar",
        "car_make": "Volkswagen",
        "car_model": "Golf",
        "car_year": 2020,
        "license_plate": "VW123",
        "car_color": "Green",
        "medical_status": "asthma,high tension",
        "emergency_contact": json.dumps({
            "name": "Priya Kumar",
            "phone": "555-0107",
            "relation": "spouse"
        }),
        "share_anonymous_location": True,
        "share_anonymous_crash": False,
    },
    {
        "email": "emma.wilson@example.com",
        "password": "password123",
        "full_name": "Emma Wilson",
        "car_make": "Mazda",
        "car_model": "CX-5",
        "car_year": 2023,
        "license_plate": "MAZ456",
        "car_color": "Orange",
        "medical_status": "",
        "emergency_contact": json.dumps({
            "name": "James Wilson",
            "phone": "555-0108",
            "relation": "father"
        }),
        "share_anonymous_location": False,
        "share_anonymous_crash": True,
    },
]


def seed():
    """Seed users and create devices for each user."""
    created_users = []
    created_devices = []

    with Session(engine) as session:
        # Create users
        for user_data in sample_users:
            # Check if user already exists
            q = select(User).where(User.email == user_data["email"])
            existing = session.exec(q).first()
            if existing:
                created_users.append((user_data["email"], "exists"))
                created_devices.append((existing.id, f"device_{existing.id}", "user_exists"))
                continue

            # Create new user
            user = User(
                email=user_data["email"],
                hashed_password=get_password_hash(user_data["password"]),
                full_name=user_data["full_name"],
                car_make=user_data["car_make"],
                car_model=user_data["car_model"],
                car_year=user_data["car_year"],
                license_plate=user_data["license_plate"],
                car_color=user_data["car_color"],
                medical_status=user_data["medical_status"] if user_data["medical_status"] else None,
                emergency_contact=user_data["emergency_contact"],
                share_anonymous_location=user_data["share_anonymous_location"],
                share_anonymous_crash=user_data["share_anonymous_crash"],
                is_admin=False,
            )
            session.add(user)
            session.commit()
            session.refresh(user)
            created_users.append((user_data["email"], "created"))

            # Create a device for this user
            device_id = f"device_{user.id}_{secrets.token_hex(4)}"
            device = Device(
                device_id=device_id,
                user_id=user.id,
            )
            session.add(device)
            session.commit()
            session.refresh(device)
            created_devices.append((user.id, device_id, "created"))

        # Optionally create an admin user
        admin_email = "admin@example.com"
        q = select(User).where(User.email == admin_email)
        admin_exists = session.exec(q).first()
        if not admin_exists:
            admin = User(
                email=admin_email,
                hashed_password=get_password_hash("admin123"),
                full_name="Admin User",
                car_make="Tesla",
                car_model="Model 3",
                car_year=2023,
                license_plate="ADMIN01",
                car_color="White",
                medical_status=None,
                emergency_contact=json.dumps({
                    "name": "Emergency Admin",
                    "phone": "555-9999",
                    "relation": "admin"
                }),
                share_anonymous_location=True,
                share_anonymous_crash=True,
                is_admin=True,
            )
            session.add(admin)
            session.commit()
            session.refresh(admin)
            created_users.append((admin_email, "created_admin"))

            # Create device for admin
            admin_device = Device(
                device_id=f"device_admin_{secrets.token_hex(4)}",
                user_id=admin.id,
            )
            session.add(admin_device)
            session.commit()
            created_devices.append((admin.id, admin_device.device_id, "created_admin"))
        else:
            created_users.append((admin_email, "admin_exists"))

    # Print summary
    print("\n=== User Seeding Summary ===")
    print(f"Total users: {len(created_users)}")
    for email, status in created_users:
        print(f"  {email}: {status}")

    print("\n=== Device Seeding Summary ===")
    print(f"Total devices: {len(created_devices)}")
    for user_id, device_id, status in created_devices:
        print(f"  User {user_id}: {device_id} ({status})")

    print("\n✅ Seeding complete!")
    print("\nTest credentials:")
    print("  Email: john.doe@example.com")
    print("  Password: password123")
    print("\nAdmin credentials:")
    print("  Email: admin@example.com")
    print("  Password: admin123")


if __name__ == "__main__":
    seed()
