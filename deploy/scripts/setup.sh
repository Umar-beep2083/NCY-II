#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# MODULE 4 — SOC TEAM 4 — Master Setup Script
# Run ONCE after all config files are in place at /opt/soc-team4/
# ──────────────────────────────────────────────────────────────────
set -e
cd /opt/soc-team4

echo "============================================="
echo " SOC Team 4 — Module 4 Setup"
echo " MISP + OpenCTI Threat Intelligence Stack"
echo "============================================="

# ── Step 0: Elasticsearch kernel requirement ──────────────────────
echo "[0/6] Setting vm.max_map_count for Elasticsearch..."
sudo sysctl -w vm.max_map_count=262144
grep -qxF 'vm.max_map_count=262144' /etc/sysctl.conf \
  || echo 'vm.max_map_count=262144' | sudo tee -a /etc/sysctl.conf
echo "     vm.max_map_count OK"

# ── Step 0b: Create shared Docker network ─────────────────────────
echo "[0b/6] Creating shared soc_net Docker network..."
docker network create soc_net 2>/dev/null || echo "     soc_net already exists, skipping"

# ── Step 1: Verify Docker is running ──────────────────────────────
echo "[1/6] Checking Docker..."
docker info > /dev/null 2>&1 || { echo "ERROR: Docker not running. Start with: sudo systemctl start docker"; exit 1; }
echo "     Docker OK"

# ── Step 2: Pull all MISP images ──────────────────────────────────
echo "[2/6] Pulling MISP Docker images (may take 5-10 minutes)..."
docker compose -f docker-compose.yml pull
echo "     Images pulled OK"

# ── Step 3: Start MISP stack ──────────────────────────────────────
echo "[3/6] Starting MISP stack..."
docker compose -f docker-compose.yml up -d
echo "     Containers started"

# ── Step 4: Wait for MISP to be ready ─────────────────────────────
echo "[4/6] Waiting for MISP to be ready (up to 5 minutes)..."
MAX_WAIT=300
WAITED=0
until curl -s -o /dev/null -w "%{http_code}" http://localhost | grep -qE "200|302"; do
    sleep 10
    WAITED=$((WAITED + 10))
    echo "     Still waiting... ${WAITED}s elapsed"
    if [ "$WAITED" -ge "$MAX_WAIT" ]; then
        echo "ERROR: MISP did not become ready in 5 minutes"
        echo "Check logs with: docker compose logs misp"
        exit 1
    fi
done
echo "     MISP is UP at http://192.168.1.104"

# ── Step 5: Configure UFW firewall ────────────────────────────────
echo "[5/6] Configuring UFW firewall..."
sudo ufw allow ssh
sudo ufw allow from 192.168.1.0/24 to any port 80 comment "MISP HTTP"
sudo ufw allow from 192.168.1.0/24 to any port 443 comment "MISP HTTPS"
sudo ufw allow from 192.168.1.0/24 to any port 8080 comment "OpenCTI"
sudo ufw --force enable
echo "     Firewall configured"

# ── Step 6: Print next-step summary ───────────────────────────────
echo "[6/6] Setup complete!"
echo ""
echo "  MISP Web UI:    http://192.168.1.104"
echo "  MISP Login:     admin@admin.test / (MISP_ADMIN_PASSPHRASE from .env)"
echo "  OpenCTI:        http://192.168.1.104:8080 (start separately)"
echo ""
echo "  NEXT STEPS:"
echo "  1. Log into MISP and change the default password"
echo "  2. Create an API key: Administration -> Auth Keys -> Add"
echo "  3. Update /opt/soc-team4/.env MISP_KEY with the new key"
echo "  4. Run: bash scripts/load-feeds.sh <YOUR_API_KEY>"
echo "  5. Run: bash scripts/test-api.sh <YOUR_API_KEY>"
echo "  6. Start OpenCTI: docker compose -f opencti-compose.yml up -d"
echo ""
