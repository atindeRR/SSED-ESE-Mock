#!/usr/bin/env bash
set -euo pipefail

# Usage on Ubuntu VM:
#   HOST_REGISTRY=<HOST_IP>:5000 ./setup-vm.sh
HOST_REGISTRY="${HOST_REGISTRY:-}"
if [[ -z "$HOST_REGISTRY" ]]; then
  echo "Usage: HOST_REGISTRY=<HOST_IP>:5000 $0" >&2
  exit 1
fi

# 1. Configure UFW firewall (allow only SSH and HTTP port 80)
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
sudo ufw status

# 2. Configure insecure registry on the VM Docker daemon
sudo mkdir -p /etc/docker
cat <<EOF | sudo tee /etc/docker/daemon.json >/dev/null
{
  "insecure-registries": ["${HOST_REGISTRY}", "localhost:5000"]
}
EOF
sudo systemctl restart docker

# 3. Pull published images and start TaskFlow detached
export HOST_REGISTRY
docker compose -f docker-compose.vm.yml pull
docker compose -f docker-compose.vm.yml up -d
docker ps
