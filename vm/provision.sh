#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y ca-certificates curl gnupg ufw docker.io

systemctl enable docker
systemctl start docker
usermod -aG docker vagrant || true

# Allow host registry (192.168.56.1:5000) over HTTP inside VM
mkdir -p /etc/docker
cat <<'EOF' >/etc/docker/daemon.json
{
  "insecure-registries": ["192.168.56.1:5000"]
}
EOF
systemctl restart docker

# Configure UFW firewall: allow SSH and HTTP (80) only
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw allow 80/tcp
ufw --force enable

echo "VM provisioned with Docker and UFW."
