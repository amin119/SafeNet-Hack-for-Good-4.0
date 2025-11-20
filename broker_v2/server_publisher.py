import asyncio
import json
import websockets


class ServerPublisher:
    """Backend server that publishes location-based events to the broker"""
    
    def __init__(self, broker_url: str = "ws://localhost:8765"):
        self.broker_url = broker_url
        self.websocket = None
    
    async def connect(self):
        """Connect to the broker as a server"""
        try:
            self.websocket = await websockets.connect(self.broker_url)
            print("[server] Connected to broker")
            
            # Register as server
            register_msg = {
                "type": "register",
                "user_type": "server"
            }
            await self.websocket.send(json.dumps(register_msg))
            
            # Receive registration confirmation
            response = await self.websocket.recv()
            data = json.loads(response)
            if data.get("type") == "registered":
                print(f"[server] Registered successfully (ID: {data.get('client_id')})")
        except Exception as e:
            print(f"[server] Connection error: {e}")
    
    async def publish_event(self, event_id: int, latitude: float, longitude: float, 
                           event_type: str = "alert", message: str = ""):
        """Publish an event to drivers nearby"""
        if not self.websocket:
            print("[server] Not connected to broker")
            return
        
        try:
            event = {
                "id": event_id,
                "type": event_type,
                "message": message,
                "latitude": latitude,
                "longitude": longitude,
                "timestamp": asyncio.get_event_loop().time()
            }
            
            msg = {
                "type": "event",
                "data": event
            }
            
            await self.websocket.send(json.dumps(msg))
            print(f"[server] Published event {event_id} at ({latitude}, {longitude})")
        except Exception as e:
            print(f"[server] Error publishing event: {e}")
    
    async def interactive_mode(self):
        """Interactive mode to publish events"""
        await self.connect()
        
        print("\n[server] Interactive event publisher")
        print("Usage: id,lat,lon,type,message")
        print("Example: 1,48.8566,2.3522,alert,Traffic accident")
        print("Type 'quit' to exit\n")
        
        while True:
            try:
                user_input = input("[server] > ")
                
                if user_input.lower() == "quit":
                    break
                
                parts = user_input.split(",")
                if len(parts) < 3:
                    print("[server] Invalid format. Use: id,lat,lon,[type],[message]")
                    continue
                
                event_id = int(parts[0].strip())
                latitude = float(parts[1].strip())
                longitude = float(parts[2].strip())
                event_type = parts[3].strip() if len(parts) > 3 else "alert"
                message = parts[4].strip() if len(parts) > 4 else ""
                
                await self.publish_event(event_id, latitude, longitude, event_type, message)
            
            except ValueError:
                print("[server] Error: Invalid input format")
            except Exception as e:
                print(f"[server] Error: {e}")
        
        if self.websocket:
            await self.websocket.close()
            print("[server] Disconnected")


async def main():
    """Run the server publisher in interactive mode"""
    publisher = ServerPublisher(broker_url="ws://localhost:8765")
    await publisher.interactive_mode()


if __name__ == "__main__":
    asyncio.run(main())
