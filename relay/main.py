import json
import asyncio
from fastapi import FastAPI, WebSocket
from fastapi.middleware.cors import CORSMiddleware
from paho.mqtt import client as mqtt
import ssl
import uvicorn

# -------------------------------
# MQTT BROKER CONFIG
# -------------------------------
BROKER_HOST = "e397e60bce8f4bea88570d6e596d34d1.s1.eu.hivemq.cloud"
BROKER_PORT = 8883
MQTT_USERNAME = "hivemq.webclient.1763722536978"
MQTT_PASSWORD = "u7T9&%so0iD2*UgIAS<y"
TOPIC = "/events/snx1xf"

# -------------------------------
# FASTAPI + CORS
# -------------------------------
app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# -------------------------------
# ACTIVE WEBSOCKET CLIENTS
# -------------------------------
connected_clients = set()

async def broadcast(message: str):
    """Send message to all connected WebSocket clients."""
    for ws in list(connected_clients):
        try:
            await ws.send_text(message)
        except:
            connected_clients.remove(ws)

# -------------------------------
# MQTT CALLBACKS
# -------------------------------
def on_connect(client, userdata, flags, rc):
    print("[MQTT] Connected with code", rc)
    client.subscribe(TOPIC)
    print(f"[MQTT] Subscribed to: {TOPIC}")

def on_message(client, userdata, msg):
    payload = msg.payload.decode()
    print(f"[MQTT] {msg.topic}: {payload}")

    asyncio.run(
        broadcast(json.dumps({
            "topic": msg.topic,
            "payload": json.loads(payload)
        }))
    )

# -------------------------------
# MQTT CLIENT INIT
# -------------------------------
mqtt_client = mqtt.Client()
mqtt_client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
mqtt_client.tls_set(cert_reqs=ssl.CERT_REQUIRED, tls_version=ssl.PROTOCOL_TLS)
mqtt_client.on_connect = on_connect
mqtt_client.on_message = on_message
mqtt_client.connect(BROKER_HOST, BROKER_PORT)
mqtt_client.loop_start()

# -------------------------------
# WEBSOCKET ENDPOINT
# -------------------------------
@app.websocket("/stream")
async def websocket_endpoint(websocket: WebSocket):
    await websocket.accept()
    connected_clients.add(websocket)
    print("[WS] Client connected.")

    try:
        while True:
            await websocket.receive_text()  
    except:
        connected_clients.remove(websocket)
        print("[WS] Client disconnected.")

# -------------------------------
# UVICORN SERVER RUNNER
# -------------------------------
if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8888,
        reload=True
    )
