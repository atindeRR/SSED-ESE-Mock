#!/usr/bin/env bash
set -euo pipefail

REGISTRY_HOST="${REGISTRY_HOST:-192.168.56.1:5000}"
FRONTEND_IMG="${REGISTRY_HOST}/ssed-frontend:1.0.0"
BACKEND_IMG="${REGISTRY_HOST}/ssed-backend:1.0.0"
NET_NAME="taskflow-vm-net"

DB_NAME="${POSTGRES_DB:-taskflow}"
DB_USER="${POSTGRES_USER:-taskflow_user}"
DB_PASS="${POSTGRES_PASSWORD:-change_this_db_password}"
JWT_SECRET="${JWT_SECRET:-replace_with_a_long_random_secret}"

docker network inspect "$NET_NAME" >/dev/null 2>&1 || docker network create --driver bridge "$NET_NAME"

docker pull "$BACKEND_IMG"
docker pull "$FRONTEND_IMG"

docker rm -f taskflow-frontend taskflow-backend taskflow-redis taskflow-postgres >/dev/null 2>&1 || true

# Postgres & Redis: NO host ports published
docker run -d --name taskflow-postgres --restart unless-stopped \
  --network "$NET_NAME" --network-alias postgres \
  -e POSTGRES_DB="$DB_NAME" \
  -e POSTGRES_USER="$DB_USER" \
  -e POSTGRES_PASSWORD="$DB_PASS" \
  -v /opt/taskflow/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro \
  postgres:16-alpine

docker run -d --name taskflow-redis --restart unless-stopped \
  --network "$NET_NAME" --network-alias redis \
  redis:7-alpine

# Backend: NO host ports published
docker run -d --name taskflow-backend --restart unless-stopped \
  --network "$NET_NAME" --network-alias backend \
  -e PORT=3000 \
  -e DATABASE_URL="postgresql://${DB_USER}:${DB_PASS}@postgres:5432/${DB_NAME}" \
  -e REDIS_URL="redis://redis:6379" \
  -e JWT_SECRET="$JWT_SECRET" \
  "$BACKEND_IMG"

# Frontend Nginx: ONLY port 80 published
docker run -d --name taskflow-frontend --restart unless-stopped \
  --network "$NET_NAME" --network-alias frontend \
  -p 80:80 \
  "$FRONTEND_IMG"

docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
