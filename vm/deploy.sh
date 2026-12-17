#!/usr/bin/env bash
set -euo pipefail

if (( $# != 3 )); then
  echo "Usage: bash vm/deploy.sh ubuntu@VM_IP /absolute/path/to/ssh_key REGISTRY_HOST:PORT" >&2
  exit 2
fi

vm=$1
ssh_key=$2
registry=$3
if [[ ! $registry =~ ^[a-zA-Z0-9.-]+:[0-9]+$ ]]; then
  echo "Expected a registry host and port such as 192.168.64.1:5000" >&2
  exit 2
fi

cd "$(dirname "$0")/.."
ssh_opts=(-i "$ssh_key" -o BatchMode=yes)
ssh "${ssh_opts[@]}" "$vm" 'cloud-init status --wait && mkdir -p ~/ssed-taskflow'
tar -cf - docker-compose.yml backend/db/init.sql vm/compose.override.yml | ssh "${ssh_opts[@]}" "$vm" \
  'tar -xf - -C ~/ssed-taskflow'

ssh "${ssh_opts[@]}" "$vm" "bash -s -- '$registry'" <<'REMOTE'
set -euo pipefail
registry=$1
cd ~/ssed-taskflow
mkdir -p frontend

# Preserve any existing Docker daemon settings on the lab VM.
changed=$(sudo python3 - "$registry" <<'PY'
import json
import sys
from pathlib import Path

path = Path("/etc/docker/daemon.json")
config = json.loads(path.read_text()) if path.exists() else {}
registries = config.setdefault("insecure-registries", [])
if sys.argv[1] not in registries:
    registries.append(sys.argv[1])
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(config, indent=2) + "\n")
    print("yes")
PY
)
if [[ $changed == yes ]]; then
  sudo systemctl restart docker
fi

if [[ ! -f .env ]]; then
  umask 077
  db_password=$(openssl rand -hex 24)
  jwt_secret=$(openssl rand -hex 32)
  cat > .env <<ENV
POSTGRES_PASSWORD=$db_password
DATABASE_URL=postgresql://taskflow_user:$db_password@postgres:5432/taskflow
JWT_SECRET=$jwt_secret
ENV
fi

export TASKFLOW_REGISTRY=$registry TASKFLOW_HTTP_PORT=80 TASKFLOW_BIND_IP=0.0.0.0
compose=(docker compose -f docker-compose.yml -f vm/compose.override.yml)
"${compose[@]}" pull
"${compose[@]}" up -d --no-build --wait
"${compose[@]}" ps
sudo ufw status
REMOTE
