import pygeohash as pgh
import paho.mqtt.client as mqtt
import json
import ssl
import time
from typing import List, Dict, Tuple

# --- PRODUCTION CONFIGURATION ---
# >>>>>> IMPORTANT: REPLACE THESE PLACEHOLDERS WITH YOUR PRIVATE SERVER DETAILS <<<<<<
BROKER_HOST = "e397e60bce8f4bea88570d6e596d34d1.s1.eu.hivemq.cloud" 
BROKER_PORT = 8883                 
MQTT_USERNAME = "hivemq.webclient.1763722536978"               
MQTT_PASSWORD = "u7T9&%so0iD2*UgIAS<y"               

# --- General Configuration ---
CLIENT_ID = f"Secure_Geohash_Publisher_{int(time.time())}"
TOPIC_PREFIX = "/events/" 
GEOHASH_PRECISION = 6

# The location of the incident/warning (This defines the Geohash topic)
INCIDENT_LAT = 36.829333 
INCIDENT_LON = 10.196726 

# --- Hardcoded Warning Content ---
# This message will be sent every time the script is executed.
BASE_WARNING_MESSAGE = {
    "id": "ALERT_12345",
    "type": "HAZARD_LEVEL_CRITICAL",
    "message": "Immediate danger! Structural integrity failure detected in local grid area.",
    "latitude": INCIDENT_LAT,
    "longitude": INCIDENT_LON,
    "geohash": "", 
    "timestamp": "" 
}

# --- Geohash Logic ---

def get_current_geohash(latitude, longitude, precision=GEOHASH_PRECISION) -> str:
    """Encodes GPS coordinates into a Geohash string."""
    return pgh.encode(latitude, longitude, precision=precision)

def get_central_topic(latitude, longitude) -> str:
    """Calculates the central Geohash and formats it as the target MQTT topic."""
    geohash_code = get_current_geohash(latitude, longitude)
    return f"{TOPIC_PREFIX}{geohash_code}"

# --- MQTT Publisher Logic ---

def on_connect(client, userdata, flags, rc):
    """The callback function for when the client receives a CONNACK response."""
    if rc == 0:
        print(f"[MQTT] Connected successfully to private broker: {BROKER_HOST}:{BROKER_PORT}")
        # Signal that the client is ready to publish
        userdata['connected'] = True
    else:
        print(f"[MQTT] Failed to connect, return code {rc}. Check credentials, host, and port.")
        userdata['connected'] = False

def publish_secure_warning():
    """
    Connects securely to the broker and publishes the hardcoded warning payload 
    to the appropriate Geohash topic.
    """
    
    # User data dictionary to track connection status
    user_data = {'connected': False} 
    client = mqtt.Client(client_id=CLIENT_ID, protocol=mqtt.MQTTv311, userdata=user_data)
    client.on_connect = on_connect
    
    if not BROKER_HOST or BROKER_HOST == "YOUR_PRIVATE_HIVEMQ_HOST.hivemq.cloud":
        print("FATAL ERROR: Please update BROKER_HOST and credentials at the top of the file.")
        return

    try:
        # Set Username and Password
        client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
        
        # Configure TLS/SSL for secure connection
        client.tls_set(cert_reqs=ssl.CERT_REQUIRED, tls_version=ssl.PROTOCOL_TLS)
        
        # Connect to the broker
        print(f"Attempting secure connection to {BROKER_HOST}...")
        client.connect(BROKER_HOST, BROKER_PORT, 60)
        client.loop_start() # Start network loop to handle connection asynchronously

        # Wait up to 5 seconds for connection to be established
        timeout = 5
        start_time = time.time()
        while not user_data['connected'] and (time.time() - start_time < timeout):
            time.sleep(0.1)

        if not user_data['connected']:
            print("[ERROR] Connection timed out.")
            return

        # 1. Determine the exact topic to publish to
        target_topic = get_central_topic(INCIDENT_LAT, INCIDENT_LON)
        geohash_code = target_topic.split('/')[-1]
        
        # 2. Finalize the warning payload
        warning_payload = BASE_WARNING_MESSAGE.copy()
        warning_payload["geohash"] = geohash_code
        warning_payload["timestamp"] = time.strftime("%Y-%m-%d %H:%M:%S")

        payload_str = json.dumps(warning_payload, indent=4)
        
        # 3. Publish the message
        # QoS 1 (At least once) is recommended for critical warnings.
        result = client.publish(target_topic, payload_str, qos=1)
        result.wait_for_publish() # Wait until the message is confirmed published

        if result.rc == mqtt.MQTT_ERR_SUCCESS:
            print("\n--- WARNING PUBLISHED SUCCESSFULLY ---")
            print(f"Target Topic: **{target_topic}**")
            print(f"Geohash: **{geohash_code}**")
            print("Payload (JSON):\n", payload_str)
        else:
            print(f"\nFailed to publish message. Return code: {result.rc}")

    except Exception as e:
        print(f"\n[CRITICAL ERROR] An exception occurred during publishing: {e}")
        
    finally:
        print("\nPublisher finished. Disconnecting...")
        client.loop_stop()
        client.disconnect()


if __name__ == "__main__":
    publish_secure_warning()