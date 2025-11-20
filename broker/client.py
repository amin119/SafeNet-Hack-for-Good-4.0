# client.py
import asyncio, json, uuid
from nats.aio.client import Client as NATS

CLIENT_ID = f"client.{uuid.uuid4()}"

IP="192.168.1.28"
PORT=4222

async def main():
    nc = NATS()
    await nc.connect(f"{IP}:{PORT}")

    # Subscribe to unique inbox
    inbox = await nc.subscribe(CLIENT_ID)
    print("[client] listening on:", CLIENT_ID)

    # Send request to read all messages where id = 123
    req = {"id": 125}
    await nc.publish("client.filter", json.dumps(req).encode(), reply=CLIENT_ID)
    print("[client] requested:", req)

    # Receive both past + future events
    try:
        while True:
            try:
                msg = await inbox.next_msg(timeout=30)  # 30 second timeout
                event = json.loads(msg.data.decode())
                print("[client] GOT:", event)
            except Exception as timeout_err:
                print(f"[client] No messages received (timeout): {timeout_err}")
                break
    except KeyboardInterrupt:
        print("[client] Interrupted by user")
    finally:
        await nc.close()
        print("[client] Connection closed")

asyncio.run(main())
