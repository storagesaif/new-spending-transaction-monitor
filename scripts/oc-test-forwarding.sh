#!/bin/bash
# scripts/oc-test-forwarding.sh

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE=${NAMESPACE:-spending-transaction-monitor}
PROJECT_NAME=${PROJECT_NAME:-spending-monitor}

# Services and ports
API_SVC="${PROJECT_NAME}-api"
API_PORT=8000
KEYCLOAK_SVC="${PROJECT_NAME}-keycloak"
KEYCLOAK_PORT=8080
DB_SVC="${PROJECT_NAME}-db"
DB_PORT=5432

# PID file to track background processes
PID_FILE=".oc-test-forwards.pids"

# Get Keycloak Route URL for proper token issuance
get_keycloak_route() {
    local host=$(oc get route spending-monitor-keycloak -n $NAMESPACE -o jsonpath='{.spec.host}' 2>/dev/null || echo "")
    if [ -n "$host" ]; then
        echo "https://$host"
    else
        echo "http://localhost:8080"
    fi
}

KEYCLOAK_ROUTE_URL=$(get_keycloak_route)

stop_forwards() {
    if [ -f "$PID_FILE" ]; then
        echo -e "${YELLOW}🛑 Stopping OpenShift port-forwards...${NC}"
        while read pid; do
            if ps -p $pid > /dev/null; then
                kill $pid 2>/dev/null || true
            fi
        done < "$PID_FILE"
        rm "$PID_FILE"
        echo -e "${GREEN}✅ Port-forwards stopped.${NC}"
    else
        # Try finding by process name as a fallback
        pkill -f "oc port-forward" > /dev/null 2>&1 || true
    fi
}

# Handle cleanup on exit if running in "run" mode
cleanup() {
    stop_forwards
}

start_forwards() {
    echo -e "${BLUE}🚀 Starting OpenShift port-forwards for testing...${NC}"
    echo -e "${BLUE}   Namespace: $NAMESPACE${NC}"
    
    # Ensure any old ones are stopped
    stop_forwards
    
    # Start forwards in background
    oc port-forward service/$API_SVC $API_PORT:$API_PORT -n $NAMESPACE > /dev/null 2>&1 &
    echo $! >> "$PID_FILE"
    oc port-forward service/$KEYCLOAK_SVC $KEYCLOAK_PORT:$KEYCLOAK_PORT -n $NAMESPACE > /dev/null 2>&1 &
    echo $! >> "$PID_FILE"
    oc port-forward service/$DB_SVC $DB_PORT:$DB_PORT -n $NAMESPACE > /dev/null 2>&1 &
    echo $! >> "$PID_FILE"
    
    echo -e "${YELLOW}⏳ Waiting for ports to be ready...${NC}"
    
    # Function to check if a port is responding
    wait_for_port() {
        local port=$1
        local max_attempts=15
        local attempt=1
        while [ $attempt -le $max_attempts ]; do
            if nc -z localhost $port >/dev/null 2>&1; then
                return 0
            fi
            sleep 1
            attempt=$((attempt + 1))
        done
        return 1
    }
    
    if wait_for_port $API_PORT && wait_for_port $KEYCLOAK_PORT && wait_for_port $DB_PORT; then
        echo -e "${GREEN}✅ All ports ($API_PORT, $KEYCLOAK_PORT, $DB_PORT) are ready!${NC}"
    else
        echo -e "${RED}❌ Timeout waiting for ports. Check your 'oc' connection and namespace.${NC}"
        stop_forwards
        exit 1
    fi
}

case "$1" in
    "start")
        start_forwards
        echo -e "${YELLOW}💡 Forwards are running in the background.${NC}"
        echo -e "${YELLOW}💡 Use '$0 stop' to shut them down.${NC}"
        ;;
    "stop")
        stop_forwards
        ;;
    run)
        # Run-and-wrap mode
        shift
        start_forwards
        # Set up cleanup trap
        trap cleanup EXIT INT TERM
        echo -e "${BLUE}🏃 Running command with KEYCLOAK_URL=$KEYCLOAK_ROUTE_URL: $@${NC}"
        KEYCLOAK_URL=$KEYCLOAK_ROUTE_URL "$@"
        ;;
    *)
        echo "Usage: $0 {start|stop|run <command>}"
        exit 1
        ;;
esac
