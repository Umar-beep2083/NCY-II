#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# MODULE 4 — API Test Suite
# Run after MISP is up and IOCs are loaded
# Usage: ./test-api.sh YOUR_API_KEY
# ──────────────────────────────────────────────────────────────────

API_KEY="${1:-$(grep MISP_KEY /opt/soc-team4/.env | cut -d= -f2)}"
MISP_URL="http://localhost"
PASS=0
FAIL=0

if [ -z "$API_KEY" ] || [ "$API_KEY" = "PLACEHOLDER_REPLACE_AFTER_MISP_SETUP" ]; then
    echo "ERROR: Provide API key as argument: ./test-api.sh YOUR_KEY"
    echo "       Or update .env MISP_KEY first"
    exit 1
fi

run_test() {
    local NAME="$1"
    local RESULT="$2"
    local EXPECT="$3"
    if echo "$RESULT" | grep -qE "$EXPECT"; then
        echo "  [PASS] $NAME"
        PASS=$((PASS + 1))
    else
        echo "  [FAIL] $NAME"
        echo "         Expected to find: $EXPECT"
        echo "         Got: $(echo "$RESULT" | head -c 200)"
        FAIL=$((FAIL + 1))
    fi
}

echo "============================================="
echo " MODULE 4 — MISP API Test Suite"
echo " Target: $MISP_URL"
echo "============================================="

# ── Test 1: Web UI accessible ─────────────────────────────────────
echo ""
echo "[ Test 1: MISP Web UI Accessibility ]"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$MISP_URL")
run_test "MISP Web UI returns HTTP 200/302" "$HTTP_CODE" "200|302"

# ── Test 2: API authentication ────────────────────────────────────
echo ""
echo "[ Test 2: API Authentication ]"
AUTH_RESULT=$(curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" \
    "$MISP_URL/users/view/me.json")
run_test "API key authentication succeeds" "$AUTH_RESULT" "email"

# ── Test 3: Known bad IP lookup ───────────────────────────────────
echo ""
echo "[ Test 3: IOC Lookup — Known Malicious IP ]"
IP_RESULT=$(curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" \
    -X POST "$MISP_URL/attributes/restSearch" \
    -d '{"value":"185.220.101.1","type":"ip-dst"}')
run_test "IP 185.220.101.1 found in MISP" "$IP_RESULT" "185.220.101.1"

# ── Test 4: Domain lookup ─────────────────────────────────────────
echo ""
echo "[ Test 4: IOC Lookup — Malicious Domain ]"
DOMAIN_RESULT=$(curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" \
    -X POST "$MISP_URL/attributes/restSearch" \
    -d '{"value":"malware-test.example.com","type":"domain"}')
run_test "Test domain found in MISP" "$DOMAIN_RESULT" "malware-test.example.com"

# ── Test 5: MD5 hash lookup ───────────────────────────────────────
echo ""
echo "[ Test 5: IOC Lookup — MD5 Hash ]"
HASH_RESULT=$(curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" \
    -X POST "$MISP_URL/attributes/restSearch" \
    -d '{"value":"d41d8cd98f00b204e9800998ecf8427e","type":"md5"}')
run_test "Test MD5 hash found in MISP" "$HASH_RESULT" "d41d8cd98f00b204e9800998ecf8427e"

# ── Test 6: Feed data loaded ──────────────────────────────────────
echo ""
echo "[ Test 6: Feed Data Loaded ]"
EVENTS_RESULT=$(curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    "$MISP_URL/events/index")
EVENT_COUNT=$(echo "$EVENTS_RESULT" | python3 -c \
    "import sys,json; data=json.load(sys.stdin); print(len(data))" 2>/dev/null || echo "0")
if [ "$EVENT_COUNT" -gt "0" ]; then
    echo "  [PASS] Feed data loaded ($EVENT_COUNT events found)"
    PASS=$((PASS + 1))
else
    echo "  [FAIL] No events found — fetch feeds first"
    FAIL=$((FAIL + 1))
fi

# ── Test 7: Team 5 integration query format ───────────────────────
echo ""
echo "[ Test 7: Team 5 Integration Format Test ]"
TEAM5_RESULT=$(curl -s \
    -X POST \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" \
    http://192.168.1.104/attributes/restSearch \
    -d '{
        "value": "185.220.101.1",
        "type": "ip-dst",
        "returnFormat": "json"
    }')
run_test "Team 5 format query returns valid JSON" "$TEAM5_RESULT" "response"

# ── Summary ───────────────────────────────────────────────────────
echo ""
echo "============================================="
echo " RESULTS: $PASS passed, $FAIL failed"
if [ "$FAIL" -eq 0 ]; then
    echo " STATUS: ALL TESTS PASSED — Module 4 Ready"
else
    echo " STATUS: FAILURES DETECTED — Review above"
fi
echo "============================================="
