import asyncio
import json


class TCPBrokerClient:
    """Client that connects to TCP broker and queries stored messages"""
    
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
            print(f"[client] Connected to broker at {self.broker_host}:{self.broker_port}")
            
            # Register as client
            register_msg = {
                "type": "register",
                "client_type": "client"
            }
            self.writer.write(json.dumps(register_msg).encode() + b'\n')
            await self.writer.drain()
            
            # Receive registration confirmation
            response_data = await self.reader.readline()
            response = json.loads(response_data.decode().strip())
            
            if response.get("status") == "registered":
                self.client_id = response.get("client_id")
                print(f"[client] Registered as client (ID: {self.client_id})")
                return True
            else:
                print(f"[client] Registration failed: {response}")
                return False
        except Exception as e:
            print(f"[client] Connection error: {e}")
            return False
    
    async def query_messages(self, query: dict):
        """Query messages from the broker"""
        if not self.writer:
            print("[client] Not connected to broker")
            return None
        
        try:
            msg = {
                "type": "query",
                "query": query
            }
            self.writer.write(json.dumps(msg).encode() + b'\n')
            await self.writer.drain()
            
            # Receive results
            response_data = await self.reader.readline()
            response = json.loads(response_data.decode().strip())
            
            return response
        except Exception as e:
            print(f"[client] Error querying messages: {e}")
            return None
    
    async def get_stats(self):
        """Get broker statistics"""
        if not self.writer:
            print("[client] Not connected to broker")
            return None
        
        try:
            msg = {"type": "stats"}
            self.writer.write(json.dumps(msg).encode() + b'\n')
            await self.writer.drain()
            
            # Receive stats
            response_data = await self.reader.readline()
            response = json.loads(response_data.decode().strip())
            
            return response
        except Exception as e:
            print(f"[client] Error getting stats: {e}")
            return None
    
    async def interactive_mode(self):
        """Interactive mode to query messages"""
        if not await self.connect():
            return
        
        print("\n[client] Interactive message query")
        print("\nAvailable query filters:")
        print('  recent: {"filter_type": "recent", "limit": 5}')
        print('  by_tags: {"filter_type": "by_tags", "tags": ["tag1"], "limit": 5}')
        print('  by_content: {"filter_type": "by_content", "key": "type", "value": "alert", "limit": 5}')
        print('  by_sender_type: {"filter_type": "by_sender_type", "sender_type": "server", "limit": 5}')
        print('  all: {"filter_type": "all", "limit": 10}')
        print('  stats: type "stats"')
        print('  quit: to exit\n')
        
        while True:
            try:
                user_input = input("[client] > ").strip()
                
                if user_input.lower() == "quit":
                    break
                
                if user_input.lower() == "stats":
                    response = await self.get_stats()
                    print(f"\n{json.dumps(response, indent=2)}\n")
                else:
                    # Parse JSON query
                    query = json.loads(user_input)
                    response = await self.query_messages(query)
                    
                    if response:
                        if response.get("status") == "success":
                            print(f"\n[client] Found {response.get('count')} messages:")
                            for msg in response.get("messages", []):
                                print(f"\n  ID: {msg['id']}")
                                print(f"  From: {msg['sender_id']}")
                                print(f"  Content: {msg['content']}")
                                print(f"  Tags: {msg.get('tags', [])}")
                        else:
                            print(f"\n[client] Error: {response}\n")
            
            except json.JSONDecodeError:
                print("[client] Invalid JSON format")
            except Exception as e:
                print(f"[client] Error: {e}")
        
        if self.writer:
            self.writer.close()
            await self.writer.wait_closed()
            print("[client] Disconnected")


async def main():
    """Run the client in interactive mode"""
    client = TCPBrokerClient(broker_host="localhost", broker_port=9999)
    await client.interactive_mode()


if __name__ == "__main__":
    asyncio.run(main())
