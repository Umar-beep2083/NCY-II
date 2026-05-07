#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# MODULE 4 — Add Test IOCs to MISP via API
# Usage: ./add-test-iocs.sh YOUR_API_KEY
# ──────────────────────────────────────────────────────────────────

API_KEY="${1:-$(grep MISP_KEY /opt/soc-team4/.env | cut -d= -f2)}"
MISP_URL="http://localhost"

if [ -z "$API_KEY" ] || [ "$API_KEY" = "PLACEHOLDER_REPLACE_AFTER_MISP_SETUP" ]; then
    echo "ERROR: Provide API key: ./add-test-iocs.sh YOUR_KEY"
    exit 1
fi

echo "============================================="
echo " MODULE 4 — Test IOC Loader"
echo "============================================="

# Create the test event
echo "[1/3] Creating test event..."
CREATE_RESP=$(curl -s \
  -H "Authorization: $API_KEY" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -X POST "$MISP_URL/events" \
  -d '{
    "info": "Team 4 Test Malicious Indicators",
    "distribution": 0,
    "threat_level_id": 1,
    "analysis": 0
  }')

EVENT_ID=$(echo "$CREATE_RESP" | python3 -c \
  "import sys,json; print(json.load(sys.stdin)['Event']['id'])" 2>/dev/null)

if [ -z "$EVENT_ID" ]; then
    echo "ERROR: Could not create event. Response:"
    echo "$CREATE_RESP"
    exit 1
fi
echo "     Created event ID: $EVENT_ID"

# Add IOC attributes
echo "[2/3] Adding IOC attributes..."
declare -a ATTRS=(
  '{"type":"ip-dst","value":"185.220.101.1","category":"Network activity","comment":"Known Tor exit node Feodo Tracker C2","to_ids":true}'
  '{"type":"domain","value":"malware-test.example.com","category":"Network activity","comment":"Test malicious domain for enrichment validation","to_ids":true}'
  '{"type":"md5","value":"d41d8cd98f00b204e9800998ecf8427e","category":"Payload delivery","comment":"MD5 of empty file — test hash indicator","to_ids":true}'
  '{"type":"sha256","value":"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","category":"Payload delivery","comment":"SHA256 of empty file — test indicator","to_ids":true}'
  '{"type":"ip-dst","value":"10.0.0.199","category":"Network activity","comment":"Internal test IOC for lab validation","to_ids":false}'
)

for ATTR in "${ATTRS[@]}"; do
    RESULT=$(curl -s \
        -H "Authorization: $API_KEY" \
        -H "Accept: application/json" \
        -H "Content-Type: application/json" \
        -X POST "$MISP_URL/attributes/add/$EVENT_ID" \
        -d "$ATTR")
    TYPE=$(echo "$ATTR" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['type']+':'+d['value'])")
    echo "     Added: $TYPE"
done

# Publish the event
echo "[3/3] Publishing event $EVENT_ID..."
PUB_RESULT=$(curl -s \
  -H "Authorization: $API_KEY" \
  -H "Accept: application/json" \
  "$MISP_URL/events/publish/$EVENT_ID")
echo "     Publish result: $(echo "$PUB_RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('saved','unknown'))" 2>/dev/null)"

echo ""
echo " Test IOCs added and event published."
echo " View at: http://192.168.1.104/events/view/$EVENT_ID"
