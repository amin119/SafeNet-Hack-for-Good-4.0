# TCP-Based Message Broker

A TCP protocol-based broker that stores messages and provides filtering/query capabilities.

## Architecture

```
Server Client
    ↓
[STORE messages]
    ↓
TCP Broker (stores & filters)
    ↑
[QUERY messages]
    ↓
Client
```

## Files

- `broker.py` - Main TCP broker server (port 9999)
- `server_client.py` - Server that stores messages on broker
- `client.py` - Client that queries messages from broker

## Protocol

All communication is **JSON over TCP**, with each message ending in a newline (`\n`).

### Registration

**Server:**

```json
{ "type": "register", "client_type": "server" }
```

**Client:**

```json
{ "type": "register", "client_type": "client" }
```

**Response:**

```json
{ "status": "registered", "client_id": "...", "client_type": "..." }
```

### Store Message (Server → Broker)

```json
{
  "type": "store",
  "content": {
    "message": "Traffic alert",
    "severity": "high",
    "location": "Main St"
  },
  "tags": ["traffic", "alert"]
}
```

**Response:**

```json
{
  "status": "stored",
  "message_id": "...",
  "timestamp": 123456.789
}
```

### Query Messages (Client → Broker)

**By tags:**

```json
{
  "type": "query",
  "query": {
    "filter_type": "by_tags",
    "tags": ["traffic"],
    "limit": 10
  }
}
```

**By content (key-value match):**

```json
{
  "type": "query",
  "query": {
    "filter_type": "by_content",
    "key": "severity",
    "value": "high",
    "limit": 5
  }
}
```

**Recent messages:**

```json
{
  "type": "query",
  "query": {
    "filter_type": "recent",
    "limit": 10
  }
}
```

**All messages:**

```json
{
  "type": "query",
  "query": {
    "filter_type": "all",
    "limit": 20
  }
}
```

**By sender type:**

```json
{
  "type": "query",
  "query": {
    "filter_type": "by_sender_type",
    "sender_type": "server",
    "limit": 10
  }
}
```

**Response:**

```json
{
  "status": "success",
  "message_type": "query_result",
  "count": 3,
  "messages": [
    {
      "id": "msg-id-1",
      "sender_id": "server-id",
      "content": { "message": "..." },
      "timestamp": 123456.789,
      "tags": ["tag1", "tag2"]
    }
  ]
}
```

### Get Statistics

```json
{ "type": "stats" }
```

**Response:**

```json
{
  "status": "success",
  "message_type": "stats",
  "total_messages": 42,
  "active_connections": 3,
  "connections_detail": {
    "conn-id-1": "server",
    "conn-id-2": "client",
    "conn-id-3": "client"
  }
}
```

## Usage

### Terminal 1: Start Broker

```bash
python broker.py
```

### Terminal 2: Run Server (Store Messages)

```bash
python server_client.py
```

**Example inputs:**

```json
{"message": "Traffic accident on Main St", "severity": "high", "@tags": ["traffic", "alert"]}
{"message": "Pothole detected", "severity": "low", "@tags": ["road", "hazard"]}
{"message": "Weather alert", "severity": "medium", "@tags": ["weather"]}
```

### Terminal 3: Run Client (Query Messages)

```bash
python client.py
```

**Example queries:**

```json
{"filter_type": "recent", "limit": 10}
{"filter_type": "by_tags", "tags": ["traffic"], "limit": 5}
{"filter_type": "by_content", "key": "severity", "value": "high", "limit": 3}
stats
```

## Filter Types

| Filter           | Purpose                           | Parameters              |
| ---------------- | --------------------------------- | ----------------------- |
| `recent`         | Get most recent messages          | `limit`                 |
| `by_tags`        | Get messages with matching tags   | `tags` (array), `limit` |
| `by_content`     | Get messages where key=value      | `key`, `value`, `limit` |
| `by_sender`      | Get messages from specific sender | `sender_id`, `limit`    |
| `by_sender_type` | Get messages from server/client   | `sender_type`, `limit`  |
| `all`            | Get all messages                  | `limit`                 |

## Configuration

Edit `broker.py` to change:

- `BROKER_HOST` - Listen address (default: 0.0.0.0)
- `BROKER_PORT` - Listen port (default: 9999)
- `MAX_MESSAGES` - Max stored messages (default: 10000)
