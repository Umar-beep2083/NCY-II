#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# MODULE 4 — Set Static IP via Netplan
# Interface: ens33 (confirmed from installer)
# Run on the VM after switching VMware adapter to Bridged
# ──────────────────────────────────────────────────────────────────

sudo tee /etc/netplan/00-installer-config.yaml > /dev/null <<'EOF'
network:
  version: 2
  ethernets:
    ens33:
      dhcp4: no
      addresses:
        - 192.168.1.104/24
      routes:
        - to: default
          via: 192.168.1.1
      nameservers:
        addresses:
          - 8.8.8.8
          - 8.8.4.4
EOF

sudo chmod 600 /etc/netplan/00-installer-config.yaml
sudo netplan apply
echo ""
echo "Static IP applied. Verifying..."
ip addr show ens33
echo ""
ping -c 2 8.8.8.8 && echo "Internet OK" || echo "WARNING: No internet — check gateway"
