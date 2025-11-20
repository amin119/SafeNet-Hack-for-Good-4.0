import asyncio
import json
import websockets
import random


class DriverClient:
    """Driver/mobile app client that connects to the location broker"""
    
    def __init__(self, broker_url: str = "ws://localhost:8765", driver_id: str = None):
        self.broker_url = broker_url
        self.driver_id = driver_id or f"driver_{random.randint(1000, 9999)}"
        self.websocket = None
        self.latitude = 48.8566  # Default: Paris
        self.longitude = 2.3522
    
    async def connect(self):
        """Connect to the broker"""
        try:
            self.websocket = await websockets.connect(self.broker_url)
            print(f"[{self.driver_id}] Connected to broker")
            
            # Register as driver
            register_msg = {
                "type": "register",
                "user_type": "driver"
            }
            await self.websocket.send(json.dumps(register_msg))
            
            # Receive registration confirmation
            response = await self.websocket.recv()
            data = json.loads(response)
            if data.get("type") == "registered":
                print(f"[{self.driver_id}] Registered successfully (ID: {data.get('client_id')})")
        except Exception as e:
            print(f"[{self.driver_id}] Connection error: {e}")
    
    async def update_location(self, latitude: float, longitude: float):
        """Send location update to broker"""
        if not self.websocket:
            return
        
        try:
            location_msg = {
                "type": "location",
                "latitude": latitude,
                "longitude": longitude
            }
            await self.websocket.send(json.dumps(location_msg))
            print(f"[{self.driver_id}] Updated location: ({latitude}, {longitude})")
        except Exception as e:
            print(f"[{self.driver_id}] Error updating location: {e}")
    
    async def listen_for_events(self):
        """Listen for incoming events"""
        if not self.websocket:
            return
        
        try:
            async for message in self.websocket:
                data = json.loads(message)
                if data.get("type") == "event":
                    event = data.get("data", {})
                    print(f"\n[{self.driver_id}] 🚨 EVENT RECEIVED: {event}\n")
        except websockets.exceptions.ConnectionClosed:
            print(f"[{self.driver_id}] Connection closed")
        except Exception as e:
            print(f"[{self.driver_id}] Error: {e}")
    
    async def run_simulation(self, duration_seconds: int = 60):
        """
        Simulate a driver moving around and listening for events.
        Updates location every 5 seconds with random movement.
        """
        await self.connect()
        
        start_lat = self.latitude
        start_lon = self.longitude
        
        print(f"[{self.driver_id}] Starting simulation for {duration_seconds} seconds...")
        
        # Create tasks for location updates and event listening
        listener_task = asyncio.create_task(self.listen_for_events())
        
        end_time = asyncio.get_event_loop().time() + duration_seconds
        
        try:
            while asyncio.get_event_loop().time() < end_time:
                # Random movement (±0.01 degrees ≈ ±1 km)
                self.latitude = start_lat + random.uniform(-0.01, 0.01)
                self.longitude = start_lon + random.uniform(-0.01, 0.01)
                
                await self.update_location(self.latitude, self.longitude)
                await asyncio.sleep(5)  # Update every 5 seconds
        
        except KeyboardInterrupt:
            print(f"\n[{self.driver_id}] Simulation interrupted")
        finally:
            if self.websocket:
                await self.websocket.close()
            listener_task.cancel()


async def main():
    """Run a driver client simulation"""
    # Create and run a driver
    driver = DriverClient(broker_url="ws://localhost:8765")
    await driver.run_simulation(duration_seconds=120)  # Run for 2 minutes


if __name__ == "__main__":
    asyncio.run(main())
