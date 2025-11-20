# logic_service.py
import asyncio, json
from nats.aio.client import Client as NATS

client_filters = {}   # client_id -> requested_id

IP="192.168.1.28"
PORT=4222

async def main():
    nc = NATS()
    await nc.connect(f"{IP}:{PORT}")
    js = nc.jetstream()

    # Ensure stream exists
    try:
        await js.add_stream(name="EVENTS", subjects=["events.raw"])
    except:
        pass

    # Receive client requests: {"id": 123}
    async def on_filter_request(msg):
        client_id = msg.reply
        req = json.loads(msg.data)
        requested_id = req["id"]

        client_filters[client_id] = requested_id
        print(f"[logic] Client {client_id} requests id={requested_id}")

        # Send BACKLOG (past messages)
        await send_past_messages(js, nc, client_id, requested_id)

    await nc.subscribe("client.filter", cb=on_filter_request)

    # Subscribe to future messages
    async for m in (await js.subscribe("events.raw")).messages:
        event = json.loads(m.data)
        event_id = event.get("id")

        print("[logic] new event:", event)

        # Push to all clients whose filter matches
        for client_id, wanted_id in client_filters.items():
            if event_id == wanted_id:
                await nc.publish(client_id, m.data)

async def send_past_messages(js, nc, client_id, wanted_id):
    print(f"[logic] Replaying past events for client {client_id}...")

    try:
        # Push subscribe to ALL messages (from the beginning)
        consumer = await js.subscribe("events.raw", ordered_consumer=True)
        
        count = 0
        async for m in consumer.messages:
            try:
                data = json.loads(m.data)
                if data.get("id") == wanted_id:
                    await nc.publish(client_id, m.data)
                    count += 1
                    print(f"[logic] sent past event to {client_id}: {data}")
            except json.JSONDecodeError:
                pass
            
            # Exit after processing all stored messages
            try:
                info = await consumer.sub_info()
                if info.last_msg_subject == m.metadata.sequence.stream:
                    break
            except:
                # Simple timeout approach if metadata not available
                await asyncio.sleep(0.1)
        
        print(f"[logic] Replayed {count} past events for client {client_id}")
        await consumer.unsubscribe()
    except Exception as e:
        print(f"[logic] Error replaying past messages: {e}")

asyncio.run(main())
