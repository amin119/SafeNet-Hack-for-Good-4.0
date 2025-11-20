import asyncio
import json
import math
import websockets
import uuid
from dataclasses import dataclass
from typing import Dict, Set

# Configuration
BROKER_HOST = "0.0.0.0"
BROKER_PORT = 8765
RADIUS_KM = 1.0  # 1 km radius


@dataclass
class Location:
    """GPS location"""
    latitude: float
    longitude: float


@dataclass
class Client:
    """Connected client (driver/user)"""
    client_id: str
    websocket: websockets.WebSocketServerProtocol
    location: Location = None
    user_type: str = "driver"  # "driver" or "admin"


class LocationBroker:
    """WebSocket broker that routes events based on location proximity"""
    
    def __init__(self):
        self.clients: Dict[str, Client] = {}  # client_id -> Client
    
    def distance_km(self, loc1: Location, loc2: Location) -> float:
        """Calculate distance between two GPS points in km using Haversine formula"""
        R = 6371  # Earth radius in km
        lat1, lon1 = math.radians(loc1.latitude), math.radians(loc1.longitude)
        lat2, lon2 = math.radians(loc2.latitude), math.radians(loc2.longitude)
        
        dlat = lat2 - lat1
        dlon = lon2 - lon1
        
        a = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
        c = 2 * math.asin(math.sqrt(a))
        
        return R * c
    
    async def register_client(self, websocket: websockets.WebSocketServerProtocol, 
                             client_id: str, user_type: str = "driver"):
        """Register a new client connection"""
        client = Client(client_id=client_id, websocket=websocket, user_type=user_type)
        self.clients[client_id] = client
        print(f"[broker] Client {client_id} connected ({user_type})")
    
    async def unregister_client(self, client_id: str):
        """Remove a client when they disconnect"""
        if client_id in self.clients:
            del self.clients[client_id]
            print(f"[broker] Client {client_id} disconnected")
    
    async def update_location(self, client_id: str, latitude: float, longitude: float):
        """Update client's GPS location"""
        if client_id in self.clients:
            self.clients[client_id].location = Location(latitude=latitude, longitude=longitude)
            print(f"[broker] Updated {client_id} location: ({latitude}, {longitude})")
    
    async def broadcast_event(self, event: dict):
        """
        Broadcast event to all drivers within the radius of the event location.
        Event must contain: {"id": int, "latitude": float, "longitude": float, ...}
        """
        if "latitude" not in event or "longitude" not in event:
            print("[broker] Event missing location data")
            return
        
        event_location = Location(latitude=event["latitude"], longitude=event["longitude"])
        event_id = event.get("id", "unknown")
        
        # Find all drivers within radius
        nearby_drivers = []
        for client_id, client in self.clients.items():
            if client.user_type == "driver" and client.location:
                distance = self.distance_km(event_location, client.location)
                if distance <= RADIUS_KM:
                    nearby_drivers.append(client_id)
        
        print(f"[broker] Event {event_id} found {len(nearby_drivers)} drivers within {RADIUS_KM}km")
        
        # Send to all nearby drivers
        disconnected = []
        for driver_id in nearby_drivers:
            try:
                driver = self.clients[driver_id]
                message = {
                    "type": "event",
                    "data": event
                }
                await driver.websocket.send(json.dumps(message))
                print(f"[broker] Sent event {event_id} to driver {driver_id}")
            except Exception as e:
                print(f"[broker] Error sending to {driver_id}: {e}")
                disconnected.append(driver_id)
        
        # Clean up disconnected clients
        for client_id in disconnected:
            await self.unregister_client(client_id)


# Global broker instance
broker = LocationBroker()


async def handle_client(websocket: websockets.WebSocketServerProtocol, path):
    """Handle a new client connection"""
    client_id = str(uuid.uuid4())
    await broker.register_client(websocket, client_id)
    
    try:
        async for message in websocket:
            try:
                data = json.loads(message)
                msg_type = data.get("type")
                
                if msg_type == "register":
                    # Client registers with a user type
                    user_type = data.get("user_type", "driver")
                    broker.clients[client_id].user_type = user_type
                    print(f"[broker] {client_id} registered as {user_type}")
                    
                    response = {"type": "registered", "client_id": client_id}
                    await websocket.send(json.dumps(response))
                
                elif msg_type == "location":
                    # Update driver location
                    latitude = data.get("latitude")
                    longitude = data.get("longitude")
                    if latitude is not None and longitude is not None:
                        await broker.update_location(client_id, latitude, longitude)
                
                elif msg_type == "event":
                    # Server publishes an event (only accept from "server" type)
                    if broker.clients[client_id].user_type == "server":
                        event = data.get("data")
                        if event:
                            await broker.broadcast_event(event)
                
                else:
                    print(f"[broker] Unknown message type: {msg_type}")
            
            except json.JSONDecodeError:
                print(f"[broker] Invalid JSON from {client_id}")
            except Exception as e:
                print(f"[broker] Error processing message from {client_id}: {e}")
    
    except websockets.exceptions.ConnectionClosed:
        pass
    finally:
        await broker.unregister_client(client_id)


async def main():
    """Start the WebSocket broker"""
    print(f"[broker] Starting Location Broker on ws://{BROKER_HOST}:{BROKER_PORT}")
    print(f"[broker] Notification radius: {RADIUS_KM} km")
    
    async with websockets.serve(handle_client, BROKER_HOST, BROKER_PORT):
        print("[broker] Broker is running...")
        await asyncio.Future()  # run forever


if __name__ == "__main__":
    asyncio.run(main())
