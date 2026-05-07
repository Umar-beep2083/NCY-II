#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# MODULE 4 — Service Health Check
# ──────────────────────────────────────────────────────────────────

echo "============================================="
echo " MODULE 4 — Health Check"
echo " $(date)"
echo "============================================="

check_service() {
    local NAME="$1"
    local URL="$2"
    local EXPECTED="$3"
    HTTP=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$URL" 2>/dev/null)
    if echo "$HTTP" | grep -qE "$EXPECTED"; then
        echo "  [UP]   $NAME ($URL) — HTTP $HTTP"
    else
        echo "  [DOWN] $NAME ($URL) — HTTP $HTTP"
    fi
}

echo ""
echo "[ Container Status ]"
docker compose -f /opt/soc-team4/docker-compose.yml ps 2>/dev/null
docker compose -f /opt/soc-team4/opencti-compose.yml ps 2>/dev/null

echo ""
echo "[ Service Endpoints ]"
check_service "MISP Web UI"   "http://192.168.1.104"         "200|302"
check_service "MISP API"      "http://localhost/events/index" "200|401"
check_service "OpenCTI"       "http://localhost:8080"         "200|302"

echo ""
echo "[ Network Reachability ]"
ping -c 1 -W 2 192.168.1.1 > /dev/null 2>&1 \
    && echo "  [OK]   Gateway reachable" \
    || echo "  [FAIL] Gateway unreachable"
ping -c 1 -W 2 8.8.8.8 > /dev/null 2>&1 \
    && echo "  [OK]   Internet reachable" \
    || echo "  [FAIL] Internet unreachable"

echo ""
echo "[ Disk & Memory ]"
df -h / | tail -1 | awk '{print "  Disk:   " $4 " free of " $2}'
free -h | awk '/^Mem:/ {print "  Memory: " $7 " free of " $2}'
