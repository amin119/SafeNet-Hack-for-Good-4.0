import asyncio
import json
import uuid
from dataclasses import dataclass, asdict, field
from typing import Dict, List, Optional
from datetime import datetime


# Configuration
BROKER_HOST = "0.0.0.0"
BROKER_PORT = 9999
MAX_MESSAGES = 10000  # Maximum messages stored in broker


@dataclass
class Message:
    """Stored message"""
    id: str
    sender_id: str
    sender_type: str  # "server" or "client"
    content: dict
    timestamp: float
    tags: List[str] = field(default_factory=list)


@dataclass
class ClientConnection:
    """Active client connection"""
    client_id: str
    client_type: str  # "server" or "client"
    reader: asyncio.StreamReader
    writer: asyncio.StreamWriter


class TCPBroker:
    """TCP-based message broker with storage and filtering"""
    
    def __init__(self):
        self.messages: List[Message] = []  # Stored messages
        self.connections: Dict[str, ClientConnection] = {}  # Active connections
    
    def store_message(self, sender_id: str, sender_type: str, content: dict, tags: List[str] = None):
        """Store a message from server"""
        if len(self.messages) >= MAX_MESSAGES:
            # Remove oldest message to make space
            self.messages.pop(0)
        
        msg = Message(
            id=str(uuid.uuid4()),
            sender_id=sender_id,
            sender_type=sender_type,
            content=content,
            timestamp=asyncio.get_event_loop().time(),
            tags=tags or []
        )
        self.messages.append(msg)
        print(f"[broker] Stored message {msg.id} from {sender_id} (total: {len(self.messages)})")
        return msg
    
    def filter_messages(self, query: dict) -> List[Message]:
        """
        Filter stored messages based on query logic.
        
        Query format:
        {
            "filter_type": "by_tags" | "by_content" | "by_sender" | "recent" | "all",
            "tags": [...],  # for by_tags
            "key": "...", "value": "...",  # for by_content
            "sender_id": "...",  # for by_sender
            "limit": 10,  # max results
            ...
        }
        """
        filter_type = query.get("filter_type", "all")
        limit = query.get("limit", 10)
        results = []
        
        if filter_type == "by_tags":
            # Return messages with matching tags
            required_tags = query.get("tags", [])
            for msg in self.messages:
                if any(tag in msg.tags for tag in required_tags):
                    results.append(msg)
        
        elif filter_type == "by_content":
            # Return messages where content[key] == value
            key = query.get("key")
            value = query.get("value")
            for msg in self.messages:
                if key in msg.content and msg.content[key] == value:
                    results.append(msg)
        
        elif filter_type == "by_sender":
            # Return messages from specific sender
            sender_id = query.get("sender_id")
            for msg in self.messages:
                if msg.sender_id == sender_id:
                    results.append(msg)
        
        elif filter_type == "recent":
            # Return most recent messages
            results = self.messages.copy()
        
        elif filter_type == "by_sender_type":
            # Return messages from specific type (server/client)
            sender_type = query.get("sender_type")
            for msg in self.messages:
                if msg.sender_type == sender_type:
                    results.append(msg)
        
        else:  # "all"
            results = self.messages.copy()
        
        # Return most recent first and limit results
        results.reverse()
        return results[:limit]
    
    async def register_connection(self, reader: asyncio.StreamReader, 
                                 writer: asyncio.StreamWriter, client_id: str, client_type: str):
        """Register a new connection"""
        conn = ClientConnection(client_id=client_id, client_type=client_type, reader=reader, writer=writer)
        self.connections[client_id] = conn
        print(f"[broker] Connection registered: {client_id} ({client_type})")
    
    async def unregister_connection(self, client_id: str):
        """Remove a connection"""
        if client_id in self.connections:
            del self.connections[client_id]
            print(f"[broker] Connection unregistered: {client_id}")
    
    async def send_response(self, writer: asyncio.StreamWriter, response: dict):
        """Send JSON response to client"""
        try:
            json_data = json.dumps(response)
            writer.write(json_data.encode() + b'\n')
            await writer.drain()
        except Exception as e:
            print(f"[broker] Error sending response: {e}")


# Global broker instance
broker = TCPBroker()


async def handle_client(reader: asyncio.StreamReader, writer: asyncio.StreamWriter):
    """Handle a new TCP client connection"""
    addr = writer.get_extra_info('peername')
    client_id = str(uuid.uuid4())
    print(f"[broker] New connection from {addr}")
    
    try:
        # First message must be registration
        data = await reader.readline()
        if not data:
            return
        
        try:
            msg = json.loads(data.decode().strip())
            msg_type = msg.get("type")
            
            if msg_type != "register":
                response = {"status": "error", "message": "First message must be registration"}
                await broker.send_response(writer, response)
                return
            
            client_type = msg.get("client_type")  # "server" or "client"
            if client_type not in ["server", "client"]:
                response = {"status": "error", "message": "Invalid client_type"}
                await broker.send_response(writer, response)
                return
            
            await broker.register_connection(reader, writer, client_id, client_type)
            
            # Confirm registration
            response = {"status": "registered", "client_id": client_id, "client_type": client_type}
            await broker.send_response(writer, response)
        
        except json.JSONDecodeError:
            response = {"status": "error", "message": "Invalid JSON"}
            await broker.send_response(writer, response)
            return
        
        # Handle subsequent messages
        while True:
            data = await reader.readline()
            if not data:
                break
            
            try:
                msg = json.loads(data.decode().strip())
                msg_type = msg.get("type")
                
                if msg_type == "store":
                    # Server stores a message
                    if broker.connections[client_id].client_type != "server":
                        response = {"status": "error", "message": "Only servers can store messages"}
                        await broker.send_response(writer, response)
                        continue
                    
                    content = msg.get("content")
                    tags = msg.get("tags", [])
                    
                    stored_msg = broker.store_message(client_id, "server", content, tags)
                    response = {
                        "status": "stored",
                        "message_id": stored_msg.id,
                        "timestamp": stored_msg.timestamp
                    }
                    await broker.send_response(writer, response)
                
                elif msg_type == "query":
                    # Client queries for messages
                    if broker.connections[client_id].client_type != "client":
                        response = {"status": "error", "message": "Only clients can query messages"}
                        await broker.send_response(writer, response)
                        continue
                    
                    query = msg.get("query")
                    filtered_msgs = broker.filter_messages(query)
                    
                    # Convert messages to dict format
                    msg_list = [
                        {
                            "id": m.id,
                            "sender_id": m.sender_id,
                            "content": m.content,
                            "timestamp": m.timestamp,
                            "tags": m.tags
                        }
                        for m in filtered_msgs
                    ]
                    
                    response = {
                        "status": "success",
                        "message_type": "query_result",
                        "count": len(msg_list),
                        "messages": msg_list
                    }
                    await broker.send_response(writer, response)
                
                elif msg_type == "stats":
                    # Get broker statistics
                    response = {
                        "status": "success",
                        "message_type": "stats",
                        "total_messages": len(broker.messages),
                        "active_connections": len(broker.connections),
                        "connections_detail": {
                            cid: f"{conn.client_type}" 
                            for cid, conn in broker.connections.items()
                        }
                    }
                    await broker.send_response(writer, response)
                
                else:
                    response = {"status": "error", "message": f"Unknown message type: {msg_type}"}
                    await broker.send_response(writer, response)
            
            except json.JSONDecodeError:
                response = {"status": "error", "message": "Invalid JSON"}
                await broker.send_response(writer, response)
            except Exception as e:
                response = {"status": "error", "message": str(e)}
                await broker.send_response(writer, response)
    
    except asyncio.CancelledError:
        pass
    finally:
        await broker.unregister_connection(client_id)
        writer.close()
        await writer.wait_closed()


async def main():
    """Start the TCP broker"""
    print(f"[broker] Starting TCP Broker on {BROKER_HOST}:{BROKER_PORT}")
    print(f"[broker] Max stored messages: {MAX_MESSAGES}")
    
    server = await asyncio.start_server(handle_client, BROKER_HOST, BROKER_PORT)
    
    async with server:
        print("[broker] Broker is running...")
        await server.serve_forever()


if __name__ == "__main__":
    asyncio.run(main())
