#!/usr/bin/env bash
set -euo pipefail

# Lab 2 VM Deployment Script for Ubuntu (Multipass / VirtualBox)
# Usage:
#   HOST_REGISTRY=<HOST_IP>:5000 ./scripts/deploy-vm.sh

HOST_REGISTRY="${HOST_REGISTRY:-host.docker.internal:5000}"
IMAGE_TAG="${IMAGE_TAG:-1.0.0}"
POSTGRES_DB="${POSTGRES_DB:-taskflow}"
POSTGRES_USER="${POSTGRES_USER:-taskflow_user}"
POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-change_this_db_password}"
JWT_SECRET="${JWT_SECRET:-replace_with_a_long_random_secret}"

echo "[1/5] Configuring UFW firewall (allow only OpenSSH and 80/tcp)..."
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
sudo ufw status verbose

echo "[2/5] Ensuring Docker is installed and insecure-registries includes ${HOST_REGISTRY}..."
if ! command -v docker >/dev/null 2>&1; then
  sudo apt-get update -y
  sudo apt-get install -y docker.io
  sudo systemctl enable --now docker
  sudo usermod -aG docker "$USER" || true
fi

if [ ! -f /etc/docker/daemon.json ] || ! grep -q "${HOST_REGISTRY}" /etc/docker/daemon.json; then
  sudo mkdir -p /etc/docker
  cat <<EOF | sudo tee /etc/docker/daemon.json >/dev/null
{
  "insecure-registries": ["${HOST_REGISTRY}", "localhost:5000"]
}
EOF
  sudo systemctl restart docker
fi

echo "[3/5] Creating isolated Docker bridge network 'app-net'..."
docker network inspect app-net >/dev/null 2>&1 || docker network create --driver bridge app-net

echo "[4/5] Pulling TaskFlow images (${IMAGE_TAG}) from ${HOST_REGISTRY}..."
docker pull "${HOST_REGISTRY}/ssed-backend:${IMAGE_TAG}"
docker pull "${HOST_REGISTRY}/ssed-frontend:${IMAGE_TAG}"
docker pull postgres:16-alpine
docker pull redis:7-alpine

echo "[5/5] Starting PostgreSQL, Redis, Backend (internal only), and Frontend (port 80)..."
docker rm -f taskflow-frontend taskflow-backend taskflow-postgres taskflow-redis >/dev/null 2>&1 || true

docker run -d \
  --name postgres \
  --network app-net \
  --restart unless-stopped \
  -e POSTGRES_DB="${POSTGRES_DB}" \
  -e POSTGRES_USER="${POSTGRES_USER}" \
  -e POSTGRES_PASSWORD="${POSTGRES_PASSWORD}" \
  postgres:16-alpine

docker run -d \
  --name redis \
  --network app-net \
  --restart unless-stopped \
  redis:7-alpine

sleep 5

docker run -d \
  --name backend \
  --network app-net \
  --restart unless-stopped \
  -e PORT=3000 \
  -e DATABASE_URL="postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}" \
  -e REDIS_URL="redis://redis:6379" \
  -e JWT_SECRET="${JWT_SECRET}" \
  "${HOST_REGISTRY}/ssed-backend:${IMAGE_TAG}"

docker run -d \
  --name frontend \
  --network app-net \
  --restart unless-stopped \
  -p 80:80 \
  "${HOST_REGISTRY}/ssed-frontend:${IMAGE_TAG}"

echo "Deployment complete. Published ports:"
docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}"
