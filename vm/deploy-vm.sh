#!/usr/bin/env bash
# Lab 2 - Deploy TaskFlow on the Ubuntu VM from the host's local Docker registry.
# Runs on the Windows host (Git Bash). It copies the VM compose file with scp and
# starts the stack over SSH. Only port 80 (Nginx frontend) is published on the VM.
#
# Usage: VM_IP=192.168.56.150 HOST_REGISTRY_IP=192.168.56.1 bash vm/deploy-vm.sh
set -euo pipefail

VM_IP="${VM_IP:-192.168.56.150}"
VM_USER="${VM_USER:-ubuntu}"
VM_SSH_KEY="${VM_SSH_KEY:-$HOME/.ssh/ssed_vm_key}"
HOST_REGISTRY_IP="${HOST_REGISTRY_IP:-192.168.56.1}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

SSH_OPTS=(-i "$VM_SSH_KEY" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=10)

# Wait for cloud-init to finish (docker + ufw setup)
echo "[deploy] Waiting for cloud-init on ${VM_IP}..."
for i in $(seq 1 60); do
  if ssh "${SSH_OPTS[@]}" "${VM_USER}@${VM_IP}" "test -f /var/log/ssed-cloud-init.done" 2>/dev/null; then
    echo "[deploy] cloud-init finished"
    break
  fi
  sleep 5
done

ssh "${SSH_OPTS[@]}" "${VM_USER}@${VM_IP}" "mkdir -p /home/${VM_USER}/taskflow"
scp "${SSH_OPTS[@]}" "${SCRIPT_DIR}/docker-compose.vm.yml" "${SCRIPT_DIR}/deploy.env" "${VM_USER}@${VM_IP}:/home/${VM_USER}/taskflow/"
scp "${SSH_OPTS[@]}" "${REPO_DIR}/backend/db/init.sql" "${VM_USER}@${VM_IP}:/home/${VM_USER}/taskflow/init.sql"

ssh "${SSH_OPTS[@]}" "${VM_USER}@${VM_IP}" "set -e
  cd /home/${VM_USER}/taskflow
  sed -i 's/\r$//' docker-compose.vm.yml deploy.env init.sql
  cat deploy.env > .env
  echo HOST_IP=${HOST_REGISTRY_IP} >> .env
  docker compose -f docker-compose.vm.yml pull
  docker compose -f docker-compose.vm.yml up -d
  docker compose -f docker-compose.vm.yml ps"
