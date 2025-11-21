import pygeohash as pgh
import paho.mqtt.client as mqtt
import json
import ssl # Required for TLS/SSL
import time
from typing import List, Dict, Tuple

# --- PRODUCTION CONFIGURATION ---
# >>>>>> IMPORTANT: REPLACE THESE PLACEHOLDERS WITH YOUR PRIVATE SERVER DETAILS <<<<<<

# Your Private HiveMQ Hostname (e.g., 'a1b2c3d4e5f6.us-east-1.hivemq.cloud')
BROKER_HOST = "YOUR_PRIVATE_HIVEMQ_HOST.hivemq.cloud" 
# Usually 8883 for TLS/SSL encrypted connection
BROKER_PORT = 8883                 
# Your MQTT Username (e.g., from your HiveMQ Access Management)
MQTT_USERNAME = "YOUR_MQTT_USERNAME"               
# Your MQTT Password/Token
MQTT_PASSWORD = "YOUR_MQTT_PASSWORD"               

# --- General Configuration ---
CLIENT_ID = f"Secure_Geohash_Subscriber_{int(time.time())}"
TOPIC_PREFIX = "/events/" 
GEOHASH_PRECISION = 6

# The subscriber's current location (e.g., the user's phone GPS coordinates)
# This is the location the client is interested in monitoring.
SUBSCRIBER_LAT = 36.829333 # Example: Tunis Coordinates
SUBSCRIBER_LON = 10.196726 

# --- Geohash Logic ---

def get_current_geohash(latitude, longitude, precision=GEOHASH_PRECISION) -> str:
    """Encodes GPS coordinates into a Geohash string."""
    return pgh.encode(latitude, longitude, precision=precision)

def get_9_subscription_topics(current_geohash: str) -> List[Tuple[str, int]]:
    """
    Calculates the 9 Geohashes (current + 8 neighbors) and formats them 
    as (topic_string, qos) tuples for subscription.
    """
    # Use the robust step-by-step neighbor logic (Center Row)
    center = current_geohash
    left = pgh.get_adjacent(center, 'left')
    right = pgh.get_adjacent(center, 'right')
    
    # Top Row
    top_left = pgh.get_adjacent(left, 'top')
    top_center = pgh.get_adjacent(center, 'top')
    top_right = pgh.get_adjacent(right, 'top')
    
    # Bottom Row
    bottom_left = pgh.get_adjacent(left, 'bottom')
    bottom_center = pgh.get_adjacent(center, 'bottom')
    bottom_right = pgh.get_adjacent(right, 'bottom')
    
    # All 9 geohashes
    all_9_hashes = [
        top_left, top_center, top_right,
        left, center, right,
        bottom_left, bottom_center, bottom_right
    ]
    
    # Format as MQTT topics with QoS 1
    # 
    return [(f"{TOPIC_PREFIX}{h}", 1) for h in all_9_hashes]

# --- MQTT Callbacks and Execution ---

def on_connect(client, userdata, flags, rc):
    """The callback function for when the client receives a CONNACK response."""
    if rc == 0:
        print(f"[MQTT] Connected successfully to private broker: {BROKER_HOST}:{BROKER_PORT}")
        
        # 1. Calculate the 9 topics to listen to
        current_hash = get_current_geohash(SUBSCRIBER_LAT, SUBSCRIBER_LON)
        topic_list = get_9_subscription_topics(current_hash)
        
        # 2. Subscribe to all 9 topics
        result, mid = client.subscribe(topic_list)
        
        if result == mqtt.MQTT_ERR_SUCCESS:
            print(f"[MQTT] Subscribed to {len(topic_list)} Geohash topics.")
            print(f"[MQTT] Monitoring Central Geohash: {current_hash}")
        else:
            print(f"[MQTT] Subscription failed! Error code: {result}")
            
    else:
        print(f"[MQTT] Connection failed, return code {rc}. Check credentials and host.")

def on_message(client, userdata, msg):
    """The callback function for when a PUBLISH message is received from the server."""
    print("\n--- SECURE WARNING RECEIVED ---")
    print(f"Topic: {msg.topic}")
    
    try:
        # Decode the payload as JSON
        payload = json.loads(msg.payload.decode('utf-8'))
        
        # Display key information from the warning
        print(f"Type: {payload.get('type', 'N/A')}")
        print(f"Warning: {payload.get('message', 'No message content.')}")
        print(f"Published Geohash: {payload.get('geohash')}")
        print("-------------------------------")
        
    except json.JSONDecodeError:
        print(f"Received non-JSON payload: {msg.payload.decode('utf-8')}")

def run_secure_subscriber():
    """Initializes and runs the secure MQTT subscriber client."""
    client = mqtt.Client(client_id=CLIENT_ID, protocol=mqtt.MQTTv311)
    client.on_connect = on_connect
    client.on_message = on_message
    
    if not BROKER_HOST or BROKER_HOST == "YOUR_PRIVATE_HIVEMQ_HOST.hivemq.cloud":
        print("FATAL ERROR: Please update BROKER_HOST and credentials at the top of the file.")
        return

    try:
        # Set Username and Password
        client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
        
        # Configure TLS/SSL for secure connection (usually mandatory for 8883)
        # Uses default system trusted CAs for server verification
        client.tls_set(cert_reqs=ssl.CERT_REQUIRED, tls_version=ssl.PROTOCOL_TLS)
        
        # Connect
        client.connect(BROKER_HOST, BROKER_PORT, 60)
        
        # Start the network loop
        print(f"Listening securely for warnings on {BROKER_HOST}... Press Ctrl+C to stop.")
        client.loop_forever()

    except KeyboardInterrupt:
        print("\nSubscriber stopped by user.")
    except mqtt.WebsocketNotSupportedError:
        print("\n[ERROR] Connection failed. If using port 8883, ensure you are not connecting via Websockets (use standard TCP/TLS).")
    except Exception as e:
        print(f"\n[CRITICAL ERROR] Failed to connect or run subscriber. Check host, port, and network access: {e}")
    finally:
        client.disconnect()


if __name__ == "__main__":
    run_secure_subscriber()