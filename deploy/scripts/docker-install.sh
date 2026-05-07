#!/bin/bash
# ──────────────────────────────────────────────────────────────────
# Docker + Docker Compose installation on Ubuntu 22.04
# Run once via: ssh USER@192.168.1.104 "bash -s" < docker-install.sh
# ──────────────────────────────────────────────────────────────────
set -e

echo "[docker-install] Updating package lists..."
sudo apt-get update -qq

echo "[docker-install] Installing prerequisites..."
sudo apt-get install -y -qq \
  ca-certificates curl gnupg lsb-release git net-tools htop vim ufw

echo "[docker-install] Adding Docker GPG key..."
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

echo "[docker-install] Adding Docker repository..."
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

echo "[docker-install] Installing Docker Engine..."
sudo apt-get update -qq
sudo apt-get install -y -qq \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

echo "[docker-install] Adding current user to docker group..."
sudo usermod -aG docker "$USER"

echo "[docker-install] Enabling and starting Docker service..."
sudo systemctl enable docker
sudo systemctl start docker

echo "[docker-install] Verifying installation..."
docker --version
docker compose version

echo "[docker-install] Done. NOTE: Log out and back in (or run 'newgrp docker') for group to take effect."
