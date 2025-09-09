#!/bin/sh

# Set default values if not provided
export GOST_USER=${GOST_USER:-"user"}
export GOST_PASS=${GOST_PASS:-"pass"}
export GOST_SS_PASS=${GOST_SS_PASS:-"shadowsocks_password"}

echo "Starting GOST server..."
echo "Listen port: 8443 (HTTP over mTLS)"
echo "Alternative port: 8444 (Shadowsocks over mTLS)"

# Health check loop in background
(
  while true; do
    sleep 30
    # Check if GOST is running
    if ! pgrep -x gost > /dev/null; then
      echo "GOST server crashed, restarting..."
      exit 1
    fi
    # Log connection stats
    netstat -tn | grep -c :8443 | xargs echo "Active connections on port 8443:"
    netstat -tn | grep -c :8444 | xargs echo "Active connections on port 8444:"
  done
) &

# Generate self-signed certificate if not provided
if [ ! -f /certs/server.crt ]; then
  echo "Generating self-signed certificate..."
  mkdir -p /certs
  openssl req -x509 -newkey rsa:4096 -keyout /certs/server.key -out /certs/server.crt \
    -days 365 -nodes -subj "/CN=gost-server"
fi

# Substitute environment variables and start GOST
envsubst < /etc/gost/config.yml > /tmp/gost-config.yml

# Start GOST with auto-restart on failure
while true; do
  gost -C /tmp/gost-config.yml
  echo "GOST server exited, restarting in 5 seconds..."
  sleep 5
done