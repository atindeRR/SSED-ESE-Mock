#!/usr/bin/env bash
set -euo pipefail
docker compose build
docker compose push frontend backend
key="$HOME/.ssh/taskflow_vm"
mkdir -p "$HOME/.ssh"
test -f "$key" || ssh-keygen -q -t ed25519 -N '' -f "$key"
multipass launch 24.04 --name taskflow --disk 10G --memory 2G --cpus 2
multipass transfer "$key.pub" taskflow:key.pub
multipass exec taskflow -- bash -c 'cat key.pub >> ~/.ssh/authorized_keys; sudo apt-get update && sudo apt-get install -y docker.io docker-compose-v2 && sudo ufw allow OpenSSH && sudo ufw allow 80/tcp && sudo ufw --force enable'
ip=$(multipass info taskflow | awk '/IPv4:/{print $2; exit}')
multipass exec taskflow -- mkdir -p backend/db
multipass transfer docker-compose.yml .env taskflow:.
multipass transfer backend/db/init.sql taskflow:backend/db/init.sql
# Tunnel to the host registry without exposing it to the LAN.
ssh -o StrictHostKeyChecking=accept-new -o ExitOnForwardFailure=yes -i "$key" -R 5000:127.0.0.1:5000 ubuntu@"$ip" 'sudo docker compose pull && sudo BIND_IP=0.0.0.0 docker compose up -d --no-build'
sed -i "s|^VM_PUBLIC_IP=.*|VM_PUBLIC_IP=$ip|;s|^VM_SSH_KEY=.*|VM_SSH_KEY=\"$key\"|" verify.env
curl -fsS --retry 10 --retry-all-errors "http://$ip/health"
