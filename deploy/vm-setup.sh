#!/usr/bin/env bash
set -euo pipefail

# Lab 2 VM Provisioning & Deployment Script (Ubuntu 22.04/24.04)
# Usage: REGISTRY_HOST=<HOST_IP>:5000 bash vm-setup.sh

REGISTRY_HOST="${REGISTRY_HOST:-192.168.56.1:5000}"
APP_VERSION="${APP_VERSION:-1.0.0}"

echo "[1/4] Configuring Docker insecure-registries for ${REGISTRY_HOST}..."
sudo mkdir -p /etc/docker
cat <<EOF | sudo tee /etc/docker/daemon.json >/dev/null
{
  "insecure-registries": ["${REGISTRY_HOST}"]
}
EOF
sudo systemctl restart docker

echo "[2/4] Configuring UFW firewall (allow OpenSSH + 80/tcp only)..."
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
sudo ufw status verbose

echo "[3/4] Pulling versioned images from ${REGISTRY_HOST}..."
docker pull "${REGISTRY_HOST}/ssed-backend:${APP_VERSION}"
docker pull "${REGISTRY_HOST}/ssed-frontend:${APP_VERSION}"

echo "[4/4] Starting TaskFlow stack in detached mode (only port 80 published)..."
REGISTRY_HOST="${REGISTRY_HOST}" APP_VERSION="${APP_VERSION}" \
  docker compose -f docker-compose.vm.yml up -d

docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}"
