"""
Script to populate the events table with sample data.
Run from Back directory: python scripts/populate_events.py
"""
import sys
from datetime import datetime, timedelta
from sqlmodel import Session, create_engine, select
sys.path.insert(0, '.')

from models import User, Device, Event
from utils import geohash
from db import engine

def populate_events():
    """Create sample users, devices, and events."""
    
    with Session(engine) as session:
        # Check if data already exists
        existing_users = session.exec(select(User)).first()
        if existing_users:
            print("Data already exists. Clearing for fresh population...")
            # Clear existing data
            session.query(Event).delete()
            session.query(Device).delete()
            session.query(User).delete()
            session.commit()
        
        # Create sample users with car info
        
        
        users = [
            User(
                email="driver1@test.com",
                full_name="John Smith",
                hashed_password="dummy_hash",
                car_make="Toyota",
                car_model="Camry",
                car_year=2022,
                license_plate="ABC123",
                car_color="Silver",
            ),
            User(
                email="driver2@test.com",
                full_name="Jane Doe",
                hashed_password="dummy_hash",
                car_make="Honda",
                car_model="Civic",
                car_year=2021,
                license_plate="XYZ789",
                car_color="Blue",
            ),
            User(
                email="driver3@test.com",
                full_name="Bob Johnson",
                hashed_password="dummy_hash",
                car_make="Ford",
                car_model="Mustang",
                car_year=2023,
                license_plate="FAST001",
                car_color="Red",
            ),
        ]
        
        for user in users:
            session.add(user)
        session.commit()
        
        print(f"✓ Created {len(users)} users")
        
        # Create devices for each user
        devices = [
            Device(
                device_id="device_001",
                user_id=users[0].id,
                device_type="phone",
                name="John's Phone",
            ),
            Device(
                device_id="device_002",
                user_id=users[1].id,
                device_type="obd",
                name="Jane's OBD",
            ),
            Device(
                device_id="device_003",
                user_id=users[2].id,
                device_type="camera",
                name="Bob's Dashboard Cam",
            ),
        ]
        
        for device in devices:
            session.add(device)
        session.commit()
        
        print(f"✓ Created {len(devices)} devices")
        
        # Create sample events with realistic locations
        # San Francisco area coordinates
        locations = [
            {"lat": 37.7749, "lon": -122.4194, "name": "San Francisco Downtown"},
            {"lat": 37.3382, "lon": -121.8863, "name": "San Jose"},
            {"lat": 37.5485, "lon": -122.2710, "name": "Palo Alto"},
            {"lat": 37.6879, "lon": -122.0708, "name": "Oakland"},
            {"lat": 37.3044, "lon": -122.4787, "name": "Mountain View"},
        ]
        
        driver_categories = [
            ("drowsiness", "driver"),
            ("emotions", "driver"),
            ("distraction", "driver"),
            ("driving", "driver"),
            ("accident", "environment"),
            ("vehicles", "environment"),
        ]
        
        events = []
        base_time = datetime.now() - timedelta(days=30)
        
        for i in range(50):
            device = devices[i % len(devices)]
            location = locations[i % len(locations)]
            sub_cat, category = driver_categories[i % len(driver_categories)]
            
            event_time = base_time + timedelta(hours=i * 2)
            event_geohash = geohash(location["lat"], location["lon"])
            
            event = Event(
                event_id=f"evt_{i:05d}",
                device_id=device.device_id,
                driver_id=f"driver_{device.user_id}",
                category=category,
                sub_category=sub_cat,
                latitude=location["lat"],
                longitude=location["lon"],
                geohash=event_geohash,
                timestamp=event_time,
                location=location["name"],
                payload=f'{{"speed": {60 + (i % 40)}, "confidence": {0.8 + (i % 20) * 0.01}}}',
            )
            events.append(event)
            session.add(event)
        
        session.commit()
        print(f"✓ Created {len(events)} events")
        
        # Display summary
        print("\n📊 Population Summary:")
        print(f"  Users: {len(users)}")
        print(f"  Devices: {len(devices)}")
        print(f"  Events: {len(events)}")
        print("\n📍 Sample Events:")
        for i, evt in enumerate(events[:5]):
            print(f"  {i+1}. {evt.category}/{evt.sub_category} at {evt.location} (geohash: {evt.geohash})")
        print(f"  ... and {len(events) - 5} more")

if __name__ == "__main__":
    populate_events()
    print("\n✅ Population complete!")
