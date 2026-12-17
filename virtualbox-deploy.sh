#!/usr/bin/env bash
set -euo pipefail
source verify.env
target="$VM_SSH_USER@$VM_PUBLIC_IP"
opts=(-i "$VM_SSH_KEY" -o BatchMode=yes -o ConnectTimeout=12)
ssh "${opts[@]}" "$target" 'umask 077; mkdir -p taskflow/backend/db'
scp "${opts[@]}" docker-compose.yml .env "$target:taskflow/"
scp "${opts[@]}" backend/db/init.sql "$target:taskflow/backend/db/"
ssh "${opts[@]}" -o ExitOnForwardFailure=yes -R 5000:127.0.0.1:5000 "$target" '
set -e
cd taskflow
chmod 600 .env
sudo ufw status
docker compose pull --quiet
BIND_IP=192.168.56.42 docker compose up --no-build -d
docker compose ps'
curl -fsS --retry 10 --retry-all-errors "http://$VM_PUBLIC_IP/health"
