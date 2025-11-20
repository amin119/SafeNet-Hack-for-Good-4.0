import asyncio, json
from nats.aio.client import Client as NATS

IP="192.168.1.28"
PORT=4222
async def main():
    nc = NATS()
    await nc.connect(f"{IP}:{PORT}")

    js = nc.jetstream()

    while True:
        msg_text = input("Enter JSON event to publish: ")
        try:
            data = json.loads(msg_text)   # ensure valid json
        except:
            print("Invalid JSON!")
            continue

        await js.publish("events.raw", msg_text.encode())
        print("[server] published:", data)

asyncio.run(main())
