# GOST Connection Multiplexer

A high-performance tunnel solution using GOST with connection multiplexing to eliminate TLS handshake overhead.

## Quick Start

### 1. Start the Services

```bash
cd code
docker-compose up -d
```

### 2. Use the Proxy

The CLI proxy is now running on `localhost:8080`. Configure your application to use it:

```bash
# Test with curl
curl -x http://localhost:8080 https://www.google.com

# Or set environment variable
export HTTP_PROXY=http://localhost:8080
export HTTPS_PROXY=http://localhost:8080
```

### 3. Node.js Integration

```javascript
const { HttpsProxyAgent } = require('https-proxy-agent');
const agent = new HttpsProxyAgent('http://localhost:8080');

// Use with any HTTP client
fetch('https://api.example.com', { agent });
```

## How It Works

**CLI (Client) Side:**
- Listens on port 8080 as HTTP proxy
- Maintains 10 persistent mTLS connections to server
- Multiplexes requests over existing connections
- Auto-reconnects if connections drop

**SERVER Side:**
- Listens on port 8443 with mTLS
- Accepts multiplexed streams via SMUX protocol
- Forwards requests to the internet
- Supports thousands of concurrent streams

## Configuration

Edit `code/docker-compose.yml` to change:
- Authentication credentials
- Number of connections in pool
- Server address and ports

## Monitor Connections

```bash
cd code
chmod +x monitor.sh
./monitor.sh
```

## Benefits

✅ **No TLS Handshake** - Reuses existing connections  
✅ **Lower Latency** - Eliminates connection setup time  
✅ **Connection Pooling** - Load balances across 10 connections  
✅ **Auto-Recovery** - Reconnects automatically on failure  
✅ **Encrypted** - All traffic protected by TLS + optional Shadowsocks
