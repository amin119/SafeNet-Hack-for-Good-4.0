import asyncio
import json


class TCPServerClient:
    """Server that connects to TCP broker and stores messages"""
    
    def __init__(self, broker_host: str = "localhost", broker_port: int = 9999):
        self.broker_host = broker_host
        self.broker_port = broker_port
        self.reader = None
        self.writer = None
        self.client_id = None
    
    async def connect(self):
        """Connect to the broker"""
        try:
            self.reader, self.writer = await asyncio.open_connection(self.broker_host, self.broker_port)
            print(f"[server] Connected to broker at {self.broker_host}:{self.broker_port}")
            
            # Register as server
            register_msg = {
                "type": "register",
                "client_type": "server"
            }
            self.writer.write(json.dumps(register_msg).encode() + b'\n')
            await self.writer.drain()
            
            # Receive registration confirmation
            response_data = await self.reader.readline()
            response = json.loads(response_data.decode().strip())
            
            if response.get("status") == "registered":
                self.client_id = response.get("client_id")
                print(f"[server] Registered as server (ID: {self.client_id})")
                return True
            else:
                print(f"[server] Registration failed: {response}")
                return False
        except Exception as e:
            print(f"[server] Connection error: {e}")
            return False
    
    async def store_message(self, content: dict, tags: list = None):
        """Store a message on the broker"""
        if not self.writer:
            print("[server] Not connected to broker")
            return None
        
        try:
            msg = {
                "type": "store",
                "content": content,
                "tags": tags or []
            }
            self.writer.write(json.dumps(msg).encode() + b'\n')
            await self.writer.drain()
            
            # Receive confirmation
            response_data = await self.reader.readline()
            response = json.loads(response_data.decode().strip())
            
            if response.get("status") == "stored":
                msg_id = response.get("message_id")
                print(f"[server] Message stored with ID: {msg_id}")
                return msg_id
            else:
                print(f"[server] Store failed: {response}")
                return None
        except Exception as e:
            print(f"[server] Error storing message: {e}")
            return None
    
    async def interactive_mode(self):
        """Interactive mode to store messages"""
        if not await self.connect():
            return
        
        print("\n[server] Interactive message store")
        print("Usage:")
        print("  - Type JSON object: {\"message\": \"text\", \"type\": \"alert\"}")
        print("  - Add tags with: {\"message\": \"text\", \"@tags\": [\"tag1\", \"tag2\"]}")
        print("  - 'quit' to exit\n")
        
        while True:
            try:
                user_input = input("[server] > ")
                
                if user_input.lower() == "quit":
                    break
                
                # Parse JSON
                data = json.loads(user_input)
                tags = data.pop("@tags", [])
                
                await self.store_message(data, tags)
            
            except json.JSONDecodeError:
                print("[server] Invalid JSON format")
            except Exception as e:
                print(f"[server] Error: {e}")
        
        if self.writer:
            self.writer.close()
            await self.writer.wait_closed()
            print("[server] Disconnected")


async def main():
    """Run the server client in interactive mode"""
    server = TCPServerClient(broker_host="localhost", broker_port=9999)
    await server.interactive_mode()


if __name__ == "__main__":
    asyncio.run(main())
