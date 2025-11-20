# Location-Based WebSocket Broker (v2)

A WebSocket-based broker that routes events to clients based on their GPS location proximity.

## Features

- **WebSocket Connections**: Real-time bidirectional communication
- **Location Tracking**: Drivers update their GPS coordinates
- **Proximity-Based Routing**: Events only sent to drivers within a configurable radius (default: 1 km)
- **Haversine Distance Calculation**: Accurate GPS distance calculations

## Files

- `broker.py` - The main broker server
- `driver_client.py` - Driver/mobile app client with location updates
- `server_publisher.py` - Backend server that publishes events

## How it Works

1. **Drivers connect** to the broker via WebSocket and register as "driver"
2. **Drivers send location updates** periodically (lat/long)
3. **Server connects** to the broker and registers as "server"
4. **Server publishes events** with a location (lat/long, id, message, etc.)
5. **Broker calculates distances** from event location to all drivers
6. **Broker sends notifications** only to drivers within the radius

## Setup

```bash
pip install -r requirements.txt
```

## Usage

### Terminal 1: Start the Broker

```bash
python broker.py
```

### Terminal 2: Start Driver Client(s)

```bash
python driver_client.py
```

You can run multiple instances for multiple drivers.

### Terminal 3: Start Server Publisher

```bash
python server_publisher.py
```

Then type events in the format:

```
id,latitude,longitude,type,message
1,48.8566,2.3522,alert,Traffic accident
2,48.8567,2.3523,hazard,Pothole detected
```

## Message Format

### Client Registration

```json
{
  "type": "register",
  "user_type": "driver" or "server"
}
```

### Location Update

```json
{
  "type": "location",
  "latitude": 48.8566,
  "longitude": 2.3522
}
```

### Event Publication

```json
{
  "type": "event",
  "data": {
    "id": 1,
    "type": "alert",
    "message": "Traffic accident",
    "latitude": 48.8566,
    "longitude": 2.3522
  }
}
```

## Configuration

Edit `broker.py` to change:

- `BROKER_HOST` - Listen address (default: 0.0.0.0)
- `BROKER_PORT` - Listen port (default: 8765)
- `RADIUS_KM` - Proximity radius in kilometers (default: 1.0)
