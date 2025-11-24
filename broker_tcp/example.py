"""
Example usage of the TCP Broker system.
Run this to test all broker functionality.
"""

import asyncio
import json


async def server_example():
    """Example: Server storing messages"""
    from server_client import TCPServerClient
    
    server = TCPServerClient()
    if not await server.connect():
        return
    
    # Store some messages
    messages = [
        {
            "content": {"message": "Traffic accident on Main St", "severity": "high"},
            "tags": ["traffic", "alert"]
        },
        {
            "content": {"message": "Pothole detected", "severity": "low"},
            "tags": ["road", "hazard"]
        },
        {
            "content": {"message": "Weather alert - Heavy rain expected", "severity": "medium"},
            "tags": ["weather", "alert"]
        },
        {
            "content": {"message": "Construction on 5th Ave", "severity": "low"},
            "tags": ["construction", "traffic"]
        },
    ]
    
    print("[example] Storing messages...")
    for msg in messages:
        await server.store_message(msg["content"], msg["tags"])
        await asyncio.sleep(0.5)
    
    print("[example] Done storing messages")
    server.writer.close()
    await server.writer.wait_closed()


async def client_example():
    """Example: Client querying messages"""
    from client import TCPBrokerClient
    
    await asyncio.sleep(1)  # Wait for server to finish
    
    client = TCPBrokerClient()
    if not await client.connect():
        return
    
    queries = [
        {"filter_type": "recent", "limit": 5},
        {"filter_type": "by_tags", "tags": ["traffic"], "limit": 10},
        {"filter_type": "by_content", "key": "severity", "value": "high", "limit": 10},
        {"filter_type": "by_tags", "tags": ["alert"], "limit": 10},
    ]
    
    print("\n[example] Running queries...\n")
    
    for i, query in enumerate(queries, 1):
        print(f"[example] Query {i}: {query}")
        response = await client.query_messages(query)
        if response and response.get("status") == "success":
            print(f"  → Found {response.get('count')} messages")
            for msg in response.get("messages", [])[:2]:  # Show first 2
                print(f"    - {msg['content']} [tags: {msg.get('tags', [])}]")
        print()
    
    # Get stats
    print("[example] Getting broker stats...")
    stats = await client.get_stats()
    if stats:
        print(f"  → Total messages: {stats.get('total_messages')}")
        print(f"  → Active connections: {stats.get('active_connections')}")
    
    client.writer.close()
    await client.writer.wait_closed()


async def main():
    """Run both server and client examples"""
    print("=" * 50)
    print("TCP Broker Example")
    print("=" * 50)
    
    # Run server and client in parallel
    await asyncio.gather(
        server_example(),
        client_example()
    )
    
    print("\n[example] All done!")


if __name__ == "__main__":
    asyncio.run(main())
