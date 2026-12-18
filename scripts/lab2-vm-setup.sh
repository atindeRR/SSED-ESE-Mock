#!/usr/bin/env bash
# Run this script inside the Ubuntu VM (Multipass / VirtualBox) to configure
# Docker insecure registry, UFW firewall, and launch TaskFlow from the host registry.
set -euo pipefail

HOST_REGISTRY="${1:?Usage: $0 <HOST_IP>:5000 [VERSION]}"
VERSION="${2:-1.0.0}"

echo "[1/4] Configuring UFW firewall (OpenSSH + 80/tcp only)..."
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
sudo ufw status

echo "[2/4] Configuring Docker insecure-registries for ${HOST_REGISTRY}..."
sudo mkdir -p /etc/docker
cat <<EOF | sudo tee /etc/docker/daemon.json >/dev/null
{
  "insecure-registries": ["${HOST_REGISTRY}", "localhost:5000"]
}
EOF
sudo systemctl restart docker

echo "[3/4] Pulling TaskFlow images (${VERSION}) from ${HOST_REGISTRY}..."
docker pull "${HOST_REGISTRY}/ssed-backend:${VERSION}"
docker pull "${HOST_REGISTRY}/ssed-frontend:${VERSION}"

echo "[4/4] Starting TaskFlow stack on VM (only port 80 published)..."
REGISTRY_HOST="${HOST_REGISTRY%:*}" VERSION="${VERSION}" docker compose -f docker-compose.vm.yml up -d
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
