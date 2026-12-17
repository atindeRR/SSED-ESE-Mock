#!/usr/bin/env bash
set -euo pipefail

REGISTRY_HOST="${1:-192.168.56.1:5050}"

docker network inspect app-net >/dev/null 2>&1 || docker network create app-net

docker rm -f taskflow-fe taskflow-be taskflow-pg taskflow-redis >/dev/null 2>&1 || true

docker run -d \
  --name taskflow-pg \
  --restart unless-stopped \
  --network app-net \
  --network-alias postgres \
  -e POSTGRES_DB=taskflow \
  -e POSTGRES_USER=taskflow_user \
  -e POSTGRES_PASSWORD=change_this_db_password \
  -v /opt/taskflow/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro \
  postgres:16-alpine

docker run -d \
  --name taskflow-redis \
  --restart unless-stopped \
  --network app-net \
  --network-alias redis \
  redis:7-alpine

sleep 6

docker run -d \
  --name taskflow-be \
  --restart unless-stopped \
  --network app-net \
  --network-alias backend \
  -e PORT=3000 \
  -e DATABASE_URL=postgresql://taskflow_user:change_this_db_password@postgres:5432/taskflow \
  -e REDIS_URL=redis://redis:6379 \
  -e JWT_SECRET=vm_taskflow_secret_change_me \
  "${REGISTRY_HOST}/ssed-backend:1.0.0"

docker run -d \
  --name taskflow-fe \
  --restart unless-stopped \
  --network app-net \
  -p 80:80 \
  "${REGISTRY_HOST}/ssed-frontend:1.0.0"

sleep 5
docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"
sudo ufw status
