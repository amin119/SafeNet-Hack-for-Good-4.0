import requests
import json
import sys
import os
from datetime import datetime
from sqlmodel import Session, select

# Add current directory to path to import local modules
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from db import engine
from models import User, Device

# FastAPI server URL
BASE_URL = "http://localhost:8000"
EVENTS_ENDPOINT = f"{BASE_URL}/api/v1/events"

def setup_test_data():
    """Ensure we have a user with medical data and a linked device."""
    print("🛠️ Setting up test data...")
    with Session(engine) as session:
        # 1. Find first user (seeded user)
        user = session.exec(select(User)).first()
        if not user:
            print("❌ No users found. Please run seed_medical_data.py first.")
            return None, None
        
        print(f"   Using user: {user.email}")
        
        # Ensure user has car info
        user.car_make = "Tesla"
        user.car_model = "Model 3"
        user.car_color = "Red"
        session.add(user)
        
        # 2. Find or create Device linked to this user
        device_id = "test_device_linked_002"
        device = session.exec(select(Device).where(Device.device_id == device_id)).first()
        if not device:
            device = Device(
                device_id=device_id,
                user_id=user.id,
                device_type="phone",
                name="Test Phone"
            )
            session.add(device)
            print(f"   Created new device link: {device_id} -> User {user.id}")
        else:
            if device.user_id != user.id:
                device.user_id = user.id
                session.add(device)
                print(f"   Updated device link: {device_id} -> User {user.id}")
            else:
                print(f"   Device {device_id} already linked to User {user.id}")
        
        session.commit()
        return user, device_id

def test_event_metadata(user, device_id):
    """Send event and verify metadata in response."""
    event_data = {
        "category": "driver",
        "sub_category": "drowsiness",
        "device_id": device_id,
        "latitude": 36.837869,
        "longitude": 10.192485,
        "timestamp": datetime.utcnow().isoformat() + "Z"
    }
    
    print(f"\n📤 Sending event from device {device_id}...")
    try:
        response = requests.post(EVENTS_ENDPOINT, json=event_data)
        if response.status_code != 200:
            print(f"❌ Request failed: {response.status_code} {response.text}")
            return

        data = response.json()
        print("✅ Response received.")
        
        # Verify Publish Data (what goes to MQTT)
        pub_data = data.get("publish_data", {})
        print("\n🔍 Verifying MQTT Payload Data:")
        
        checks = {
            "car_make": "Tesla",
            "car_model": "Model 3",
            "car_color": "Red",
            "medical_diabetes": True, # From seed data
            "emergency_contact_name": "Jane Doe" # From seed data
        }
        
        all_passed = True
        for field, expected in checks.items():
            actual = pub_data.get(field)
            if actual == expected:
                print(f"   ✅ {field}: {actual}")
            else:
                print(f"   ❌ {field}: Expected {expected}, got {actual}")
                all_passed = False
                
        if all_passed:
            print("\n🎉 ALL METADATA CHECKS PASSED!")
        else:
            print("\n⚠️ SOME CHECKS FAILED.")

    except Exception as e:
        print(f"❌ Error: {e}")

if __name__ == "__main__":
    user, device_id = setup_test_data()
    if user and device_id:
        test_event_metadata(user, device_id)
