"""
Test script to trigger the /api/v1/events endpoint.

Usage:
    python test_event_api.py

Make sure the FastAPI server is running on http://localhost:8000
"""
import requests
import json
from datetime import datetime

# FastAPI server URL
BASE_URL = "http://localhost:8000"
EVENTS_ENDPOINT = f"{BASE_URL}/api/v1/events"

# Test event payloads
test_events = [
    {
        "category": "driver",
        "sub_category": "drowsiness",
        "device_id": "device_001",
        "latitude": 37.7749,
        "longitude": -122.4194,
        "timestamp": datetime.utcnow().isoformat() + "Z"
    },
    {
        "category": "driver",
        "sub_category": "distraction",
        "device_id": "device_002",
        "latitude": 37.3382,
        "longitude": -121.8863,
        "timestamp": datetime.utcnow().isoformat() + "Z"
    },
    {
        "category": "environment",
        "sub_category": "accident",
        "device_id": "device_003",
        "latitude": 37.5485,
        "longitude": -122.2710,
        "timestamp": datetime.utcnow().isoformat() + "Z"
    },
    {
        "category": "environment",
        "sub_category": "vehicles",
        "device_id": "device_001",
        "latitude": 37.6879,
        "longitude": -122.0708,
        "timestamp": datetime.utcnow().isoformat() + "Z"
    },
]


def test_create_event(event_data):
    """Send a single event to the API."""
    print(f"\n📤 Sending event: {event_data['category']}/{event_data['sub_category']}")
    print(f"   Location: ({event_data['latitude']}, {event_data['longitude']})")
    
    try:
        response = requests.post(EVENTS_ENDPOINT, json=event_data)
        
        if response.status_code == 200:
            result = response.json()
            print(f"✅ SUCCESS (200)")
            print(f"   Event ID: {result.get('event_id')}")
            print(f"   Topic: {result.get('topic')}")
            print(f"   Geohash: {result.get('geohash')}")
            print(f"   Response: {json.dumps(result, indent=2)}")
        else:
            print(f"❌ FAILED ({response.status_code})")
            print(f"   Error: {response.text}")
    
    except requests.exceptions.ConnectionError:
        print(f"❌ CONNECTION ERROR: Could not connect to {BASE_URL}")
        print("   Make sure FastAPI server is running: uvicorn main:app --reload")
    except Exception as e:
        print(f"❌ ERROR: {e}")


def main():
    """Run all test events."""
    print("=" * 60)
    print("🧪 EVENT API TEST SCRIPT")
    print("=" * 60)
    print(f"Target: {EVENTS_ENDPOINT}")
    
    for i, event in enumerate(test_events, 1):
        print(f"\n[{i}/{len(test_events)}]", end="")
        test_create_event(event)
    
    print("\n" + "=" * 60)
    print("✅ Test complete!")
    print("=" * 60)


if __name__ == "__main__":
    main()
