#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# MODULE 4 — Threat Feed Loader
# Enables and fetches MISP threat intelligence feeds via API
# Usage: ./load-feeds.sh YOUR_API_KEY
# ──────────────────────────────────────────────────────────────────

API_KEY="${1:-$(grep MISP_KEY /opt/soc-team4/.env | cut -d= -f2)}"
MISP_URL="http://localhost"

if [ -z "$API_KEY" ] || [ "$API_KEY" = "PLACEHOLDER_REPLACE_AFTER_MISP_SETUP" ]; then
    echo "ERROR: Provide API key: ./load-feeds.sh YOUR_KEY"
    exit 1
fi

echo "============================================="
echo " MODULE 4 — Threat Feed Loader"
echo "============================================="

# Enable all default MISP feeds
echo "[1/3] Enabling all default feeds..."
curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" \
    -X POST "$MISP_URL/feeds/enableFeeds" \
    -d '{}' | python3 -m json.tool 2>/dev/null || echo "Done"

# Trigger fetch from all enabled feeds
echo "[2/3] Fetching all feeds (takes 5-15 minutes in background)..."
FETCH_RESULT=$(curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" \
    -X GET "$MISP_URL/feeds/fetchFromAllFeeds")
echo "     Fetch started: $FETCH_RESULT"

# Wait and check event count
echo "[3/3] Waiting 60 seconds for initial fetch..."
sleep 60

EVENT_COUNT=$(curl -s \
    -H "Authorization: $API_KEY" \
    -H "Accept: application/json" \
    "$MISP_URL/events/index" | python3 -c \
    "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null || echo "unknown")

echo ""
echo " Feed load initiated. Current event count: $EVENT_COUNT"
echo " Full feed ingestion continues in background via MISP workers."
echo " Check progress: http://192.168.1.104 -> Event List"
