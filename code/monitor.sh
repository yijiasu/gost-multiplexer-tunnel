#!/bin/bash

# Connection pool monitoring script
# This script monitors the GOST connection pool and provides metrics

MONITOR_INTERVAL=${MONITOR_INTERVAL:-10}
CLIENT_HOST=${CLIENT_HOST:-"localhost"}
CLIENT_PORT=${CLIENT_PORT:-8080}
SERVER_HOST=${SERVER_HOST:-"localhost"}
SERVER_PORT=${SERVER_PORT:-8443}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to check connection status
check_connections() {
    echo "========================================="
    echo "GOST Connection Pool Monitor"
    echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "========================================="
    
    # Check client connections
    echo -e "\n${GREEN}CLIENT CONNECTIONS:${NC}"
    CLIENT_CONNS=$(netstat -tn 2>/dev/null | grep ":${CLIENT_PORT}" | grep ESTABLISHED | wc -l)
    echo "Active client connections: $CLIENT_CONNS"
    
    # Check server connections
    echo -e "\n${GREEN}SERVER CONNECTIONS:${NC}"
    SERVER_CONNS=$(netstat -tn 2>/dev/null | grep ":${SERVER_PORT}" | grep ESTABLISHED | wc -l)
    echo "Active server connections: $SERVER_CONNS"
    
    # Check multiplexed streams (if accessible)
    if command -v docker &> /dev/null; then
        echo -e "\n${GREEN}MULTIPLEXED STREAMS:${NC}"
        docker exec gost-client sh -c "ps aux | grep gost" 2>/dev/null | head -1
        docker exec gost-server sh -c "ps aux | grep gost" 2>/dev/null | head -1
    fi
    
    # Test proxy functionality
    echo -e "\n${GREEN}PROXY TEST:${NC}"
    RESPONSE=$(curl -x http://${CLIENT_HOST}:${CLIENT_PORT} -I https://www.google.com -s -o /dev/null -w "%{http_code}" --max-time 5)
    if [ "$RESPONSE" = "200" ]; then
        echo -e "${GREEN}✓ Proxy is working (HTTP $RESPONSE)${NC}"
    else
        echo -e "${RED}✗ Proxy test failed (HTTP $RESPONSE)${NC}"
    fi
    
    # Memory and CPU usage
    echo -e "\n${GREEN}RESOURCE USAGE:${NC}"
    if command -v docker &> /dev/null; then
        docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}" gost-client gost-server 2>/dev/null
    fi
}

# Function to test connection pool resilience
test_resilience() {
    echo -e "\n${YELLOW}TESTING CONNECTION POOL RESILIENCE:${NC}"
    
    # Send multiple concurrent requests
    echo "Sending 10 concurrent requests..."
    for i in {1..10}; do
        (curl -x http://${CLIENT_HOST}:${CLIENT_PORT} -I https://httpbin.org/get -s -o /dev/null -w "Request $i: %{http_code} in %{time_total}s\n" --max-time 5) &
    done
    wait
    
    echo -e "${GREEN}Resilience test completed${NC}"
}

# Function to monitor continuously
monitor_loop() {
    while true; do
        clear
        check_connections
        
        # Run resilience test every 5 iterations
        if [ $(($(date +%s) % 50)) -lt 10 ]; then
            test_resilience
        fi
        
        echo -e "\n${YELLOW}Next update in ${MONITOR_INTERVAL} seconds... (Press Ctrl+C to exit)${NC}"
        sleep $MONITOR_INTERVAL
    done
}

# Main execution
case "$1" in
    test)
        test_resilience
        ;;
    once)
        check_connections
        ;;
    *)
        monitor_loop
        ;;
esac