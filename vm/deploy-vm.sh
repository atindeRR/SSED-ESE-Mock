#!/usr/bin/env bash
# Lab 2: VM Preparation, Firewall Hardening & Container Deployment Script
# Run inside the Ubuntu VM (Multipass / VirtualBox).
# Usage: HOST_REGISTRY="<HOST_IP>:5000" bash deploy-vm.sh

set -euo pipefail

HOST_REGISTRY="${HOST_REGISTRY:-192.168.64.1:5000}"
TAG="${IMAGE_TAG:-1.0.0}"

echo "[1/5] Configuring Docker insecure-registry for ${HOST_REGISTRY}..."
sudo mkdir -p /etc/docker
if [ ! -f /etc/docker/daemon.json ]; then
  printf '{\n  "insecure-registries": ["%s"]\n}\n' "$HOST_REGISTRY" | sudo tee /etc/docker/daemon.json >/dev/null
  sudo systemctl restart docker
fi

echo "[2/5] Configuring UFW firewall (allow OpenSSH + 80/tcp only)..."
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
sudo ufw status verbose

echo "[3/5] Pulling published TaskFlow images (${TAG})..."
docker pull "${HOST_REGISTRY}/ssed-frontend:${TAG}"
docker pull "${HOST_REGISTRY}/ssed-backend:${TAG}"

# Re-tag locally so docker ps shows ssed-frontend:1.0.0 / ssed-backend:1.0.0
docker tag "${HOST_REGISTRY}/ssed-frontend:${TAG}" "localhost:5000/ssed-frontend:${TAG}"
docker tag "${HOST_REGISTRY}/ssed-backend:${TAG}" "localhost:5000/ssed-backend:${TAG}"

echo "[4/5] Starting TaskFlow stack in detached mode..."
HOST_REGISTRY="$HOST_REGISTRY" IMAGE_TAG="$TAG" docker compose -f docker-compose.vm.yml up -d

echo "[5/5] Verifying running containers and health endpoint..."
docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"
curl -fsS http://127.0.0.1/health
echo ""
