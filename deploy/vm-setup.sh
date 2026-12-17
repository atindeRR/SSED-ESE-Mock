#!/usr/bin/env bash
set -euo pipefail

# Run inside the Ubuntu VM after copying deploy/docker-compose.vm.yml and backend/db/init.sql
# Usage: REGISTRY_HOST=<HOST_IP>:5000 IMAGE_TAG=1.0.0 bash vm-setup.sh

REGISTRY_HOST="${REGISTRY_HOST:-192.168.56.1:5000}"
IMAGE_TAG="${IMAGE_TAG:-1.0.0}"

echo "[1/4] Configuring UFW firewall (allow OpenSSH + 80/tcp only)..."
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
sudo ufw status verbose

echo "[2/4] Configuring Docker insecure-registries for ${REGISTRY_HOST}..."
sudo mkdir -p /etc/docker
if [[ ! -f /etc/docker/daemon.json ]]; then
  echo "{\"insecure-registries\": [\"${REGISTRY_HOST}\"]}" | sudo tee /etc/docker/daemon.json >/dev/null
  sudo systemctl restart docker
elif ! grep -q "${REGISTRY_HOST}" /etc/docker/daemon.json; then
  echo "WARNING: Please add \"${REGISTRY_HOST}\" to /etc/docker/daemon.json insecure-registries and restart docker."
fi

echo "[3/4] Pulling images from ${REGISTRY_HOST}..."
docker pull "${REGISTRY_HOST}/ssed-backend:${IMAGE_TAG}"
docker pull "${REGISTRY_HOST}/ssed-frontend:${IMAGE_TAG}"

echo "[4/4] Starting TaskFlow stack on VM..."
REGISTRY_HOST="${REGISTRY_HOST}" IMAGE_TAG="${IMAGE_TAG}" docker compose -f docker-compose.vm.yml up -d
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
