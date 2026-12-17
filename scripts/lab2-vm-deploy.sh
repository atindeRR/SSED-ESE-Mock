#!/usr/bin/env bash
# Lab 2: deploy TaskFlow on a Multipass Ubuntu VM that pulls from the host registry.
# Run on the HOST (Linux/macOS/WSL with multipass installed), after lab2-registry-push.sh.
# Usage: HOST_IP=192.168.64.1 ./scripts/lab2-vm-deploy.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VM_NAME="${VM_NAME:-taskflow-vm}"
VM_CPUS="${VM_CPUS:-2}"
VM_MEM="${VM_MEM:-2G}"
HOST_IP="${HOST_IP:-$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="src") print $(i+1)}' | head -n1)}"
REGISTRY_PORT="${REGISTRY_PORT:-5000}"
FRONTEND_IMAGE="ssed-frontend:1.0.0"
BACKEND_IMAGE="ssed-backend:1.0.0"

if ! multipass info "${VM_NAME}" >/dev/null 2>&1; then
  multipass launch --name "${VM_NAME}" --cpus "${VM_CPUS}" --memory "${VM_MEM}" --disk 10G 22.04
fi

VM_IP="$(multipass info "${VM_NAME}" | awk '/IPv4/{print $2; exit}')"
echo "VM ${VM_NAME} IP: ${VM_IP}"
echo "Host registry address from VM: ${HOST_IP}:${REGISTRY_PORT}"
multipass transfer "${ROOT}/backend/db/init.sql" "${VM_NAME}:/home/ubuntu/init.sql"

multipass exec "${VM_NAME}" -- bash -lc "
set -euo pipefail
if ! command -v docker >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y ca-certificates curl
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  echo \"deb [arch=\$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \$(. /etc/os-release && echo \$VERSION_CODENAME) stable\" | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
  sudo apt-get update
  sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
  sudo usermod -aG docker ubuntu
fi

sudo mkdir -p /etc/docker
printf '{\"insecure-registries\": [\"%s:%s\"]}\n' '${HOST_IP}' '${REGISTRY_PORT}' | sudo tee /etc/docker/daemon.json >/dev/null
sudo systemctl restart docker
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable

sudo docker network create taskflow-net >/dev/null 2>&1 || true
sudo docker rm -f taskflow-frontend taskflow-backend taskflow-postgres taskflow-redis >/dev/null 2>&1 || true
sudo docker pull ${HOST_IP}:${REGISTRY_PORT}/${FRONTEND_IMAGE}
sudo docker pull ${HOST_IP}:${REGISTRY_PORT}/${BACKEND_IMAGE}
sudo docker pull postgres:16-alpine
sudo docker pull redis:7-alpine

sudo docker run -d --name taskflow-postgres --network taskflow-net --restart unless-stopped \
  -v /home/ubuntu/init.sql:/docker-entrypoint-initdb.d/init.sql:ro \
  -e POSTGRES_DB=taskflow -e POSTGRES_USER=taskflow_user -e POSTGRES_PASSWORD=change_this_db_password \
  postgres:16-alpine
sudo docker run -d --name taskflow-redis --network taskflow-net --restart unless-stopped redis:7-alpine
sudo docker run -d --name taskflow-backend --network taskflow-net --network-alias backend --restart unless-stopped \
  -e DATABASE_URL=postgresql://taskflow_user:change_this_db_password@taskflow-postgres:5432/taskflow \
  -e REDIS_URL=redis://taskflow-redis:6379 \
  -e JWT_SECRET=replace_with_a_long_random_secret \
  ${HOST_IP}:${REGISTRY_PORT}/${BACKEND_IMAGE}
sudo docker run -d --name taskflow-frontend --network taskflow-net --restart unless-stopped \
  -p 80:80 ${HOST_IP}:${REGISTRY_PORT}/${FRONTEND_IMAGE}
"

echo "VM deployment done. Open http://${VM_IP}"
echo "Set in verify.env: VM_PUBLIC_IP=${VM_IP} VM_SSH_KEY=<path to multipass key>"
