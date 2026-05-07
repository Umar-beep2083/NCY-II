#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# MODULE 4 — One-Shot Deploy Script
# Run this FROM YOUR WINDOWS MACHINE (via Git Bash / WSL) or from
# any Linux host that can reach 192.168.1.104.
#
# Usage: bash deploy-to-vm.sh <VM_USERNAME>
# Example: bash deploy-to-vm.sh ubuntu
#
# What it does:
#   1. Creates /opt/soc-team4 directory structure on VM
#   2. Copies all config files via SCP
#   3. Runs docker-install.sh remotely
#   4. Runs setup.sh remotely (pulls images + starts MISP)
# ──────────────────────────────────────────────────────────────────

VM_USER="${1:-ubuntu}"
VM_HOST="192.168.1.104"
LOCAL_DEPLOY="$(cd "$(dirname "$0")/.." && pwd)"

echo "============================================="
echo " MODULE 4 — Deploy to VM $VM_HOST"
echo " Local source: $LOCAL_DEPLOY"
echo " VM user: $VM_USER"
echo "============================================="

# ── Step 1: Test connectivity ──────────────────────────────────────
echo "[1/5] Testing SSH connectivity..."
ssh -o ConnectTimeout=10 -o BatchMode=yes "$VM_USER@$VM_HOST" "echo 'SSH OK'" \
  || { echo "ERROR: Cannot reach $VM_HOST. Is the VM running?"; exit 1; }

# ── Step 2: Create directory structure on VM ───────────────────────
echo "[2/5] Creating /opt/soc-team4 directories on VM..."
ssh "$VM_USER@$VM_HOST" "sudo mkdir -p /opt/soc-team4/{misp-config,opencti-config,scripts,iocs,report} && sudo chown -R \$USER:\$USER /opt/soc-team4"

# ── Step 3: Copy all files via SCP ────────────────────────────────
echo "[3/5] Copying files to VM..."
scp -r "$LOCAL_DEPLOY/.env"              "$VM_USER@$VM_HOST:/opt/soc-team4/"
scp -r "$LOCAL_DEPLOY/docker-compose.yml" "$VM_USER@$VM_HOST:/opt/soc-team4/"
scp -r "$LOCAL_DEPLOY/opencti-compose.yml" "$VM_USER@$VM_HOST:/opt/soc-team4/"
scp -r "$LOCAL_DEPLOY/scripts/"          "$VM_USER@$VM_HOST:/opt/soc-team4/"
scp -r "$LOCAL_DEPLOY/iocs/"             "$VM_USER@$VM_HOST:/opt/soc-team4/"
echo "     Files copied"

# ── Step 4: Make scripts executable and install Docker ────────────
echo "[4/5] Installing Docker on VM..."
ssh "$VM_USER@$VM_HOST" "chmod +x /opt/soc-team4/scripts/*.sh && bash /opt/soc-team4/scripts/docker-install.sh"

# ── Step 5: Run MISP setup ────────────────────────────────────────
echo "[5/5] Running MISP setup (this takes 5-10 minutes)..."
ssh "$VM_USER@$VM_HOST" "cd /opt/soc-team4 && newgrp docker <<'NEWGRP'
bash scripts/setup.sh
NEWGRP"

echo ""
echo "============================================="
echo " Deploy complete."
echo " MISP should now be running at http://$VM_HOST"
echo ""
echo " NEXT STEPS (run on VM or via ssh):"
echo " 1. ssh $VM_USER@$VM_HOST"
echo " 2. Create API key in MISP UI: http://$VM_HOST"
echo "    Admin > Auth Keys > Add Authentication Key"
echo " 3. Update .env:  nano /opt/soc-team4/.env"
echo "    Set MISP_KEY=<your-key>"
echo " 4. bash /opt/soc-team4/scripts/load-feeds.sh <KEY>"
echo " 5. bash /opt/soc-team4/scripts/add-test-iocs.sh <KEY>"
echo " 6. bash /opt/soc-team4/scripts/test-api.sh <KEY>"
echo " 7. cd /opt/soc-team4 && docker compose -f opencti-compose.yml up -d"
echo "============================================="
