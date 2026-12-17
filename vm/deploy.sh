#!/usr/bin/env bash
# Lab 2 deployment (run on the VM via SSH after `vagrant up`):
#   1. Pull the versioned images from the host's local registry
#   2. Retag them to the plain names the lab expects (ssed-frontend:1.0.0)
#   3. Run the full TaskFlow stack with docker compose (only port 80 exposed)
set -euo pipefail

REG="192.168.56.1:5000"   # host registry as seen from inside the VM

echo "==> Waiting for host registry at ${REG}"
ok=""
for i in $(seq 1 30); do
  if curl -fsS "http://${REG}/v2/" >/dev/null 2>&1; then ok=1; break; fi
  sleep 2
done
[[ -n "$ok" ]] || { echo "ERROR: host registry ${REG} unreachable from VM"; exit 1; }

echo "==> Pulling published images from ${REG}"
sudo docker pull "${REG}/ssed-frontend:1.0.0"
sudo docker pull "${REG}/ssed-backend:1.0.0"

echo "==> Retagging to ssed-frontend:1.0.0 / ssed-backend:1.0.0"
sudo docker tag "${REG}/ssed-frontend:1.0.0" ssed-frontend:1.0.0
sudo docker tag "${REG}/ssed-backend:1.0.0" ssed-backend:1.0.0

echo "==> Deploying TaskFlow stack"
mkdir -p ~/taskflow
cp /sse-repo/deploy/docker-compose.vm.yml ~/taskflow/docker-compose.yml
cp /sse-repo/.env ~/taskflow/.env
cd ~/taskflow
sudo docker compose up -d

sleep 8
echo "==> Containers running on the VM:"
sudo docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
echo "==> Local app check:"
curl -s -o /dev/null -w "http://localhost/ -> HTTP %{http_code}\n" http://localhost/
