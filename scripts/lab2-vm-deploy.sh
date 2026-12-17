#!/usr/bin/env bash
# Helper script for Lab 2 VM deployment (run inside the Ubuntu VM)
# Usage: HOST_REGISTRY="<HOST_IP>:5000" ./scripts/lab2-vm-deploy.sh
set -euo pipefail

HOST_REGISTRY="${HOST_REGISTRY:?Set HOST_REGISTRY to <HOST_IP>:5000}"
POSTGRES_DB="${POSTGRES_DB:-taskflow}"
POSTGRES_USER="${POSTGRES_USER:-taskflow_user}"
POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-change_this_db_password}"
JWT_SECRET="${JWT_SECRET:-replace_with_a_long_random_secret}"

docker network create ssed-vm-net >/dev/null 2>&1 || true
docker volume create ssed-vm-pgdata >/dev/null 2>&1 || true

docker pull "${HOST_REGISTRY}/ssed-backend:1.0.0"
docker pull "${HOST_REGISTRY}/ssed-frontend:1.0.0"
docker tag "${HOST_REGISTRY}/ssed-backend:1.0.0" "ssed-backend:1.0.0"
docker tag "${HOST_REGISTRY}/ssed-frontend:1.0.0" "ssed-frontend:1.0.0"

docker rm -f ssed-frontend ssed-backend ssed-redis ssed-postgres >/dev/null 2>&1 || true

docker run -d --name ssed-postgres --restart unless-stopped \
  --network ssed-vm-net --network-alias postgres \
  -e POSTGRES_DB="${POSTGRES_DB}" \
  -e POSTGRES_USER="${POSTGRES_USER}" \
  -e POSTGRES_PASSWORD="${POSTGRES_PASSWORD}" \
  -v ssed-vm-pgdata:/var/lib/postgresql/data \
  -v "$(pwd)/backend/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro" \
  postgres:16-alpine

docker run -d --name ssed-redis --restart unless-stopped \
  --network ssed-vm-net --network-alias redis \
  redis:7-alpine

docker run -d --name ssed-backend --restart unless-stopped \
  --network ssed-vm-net --network-alias backend \
  -e PORT=3000 \
  -e DATABASE_URL="postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}" \
  -e REDIS_URL="redis://redis:6379" \
  -e JWT_SECRET="${JWT_SECRET}" \
  ssed-backend:1.0.0

docker run -d --name ssed-frontend --restart unless-stopped \
  --network ssed-vm-net --network-alias frontend \
  -p 80:80 \
  ssed-frontend:1.0.0

echo "Lab 2 VM deployment started. Verify with: docker ps"
