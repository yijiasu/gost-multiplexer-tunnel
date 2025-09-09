#!/bin/sh

# Set default values if not provided
export GOST_SERVER_ADDR=${GOST_SERVER_ADDR:-"server:8443"}
export GOST_USER=${GOST_USER:-"user"}
export GOST_PASS=${GOST_PASS:-"pass"}

echo "Starting GOST client..."
echo "Server: ${GOST_SERVER_ADDR}"
echo "Local proxy port: 8080"

# Health check loop in background
(
  while true; do
    sleep 30
    # Check if GOST is running
    if ! pgrep -x gost > /dev/null; then
      echo "GOST client crashed, restarting..."
      exit 1
    fi
    # Check connection to server
    nc -zv ${GOST_SERVER_ADDR%:*} ${GOST_SERVER_ADDR#*:} 2>&1 | grep -q succeeded
    if [ $? -ne 0 ]; then
      echo "Cannot reach server, will retry..."
    fi
  done
) &

# Substitute environment variables and start GOST
envsubst < /etc/gost/config.yml > /tmp/gost-config.yml

# Start GOST with auto-restart on failure
while true; do
  gost -C /tmp/gost-config.yml
  echo "GOST client exited, restarting in 5 seconds..."
  sleep 5
done