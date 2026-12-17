#!/usr/bin/env bash
# Lab 2 VM provisioning (runs as root during `vagrant up`):
#   1. Docker Engine + Compose plugin
#   2. Trust the Windows host's insecure local registry (192.168.56.1:5000)
#   3. Let the vagrant user run docker without sudo
#   4. ufw firewall: allow only SSH (22) and the web port (80)
set -euo pipefail

REGISTRY_HOST="192.168.56.1"   # Windows host IP on the VirtualBox host-only network

echo "==> [1/4] Installing Docker Engine + Compose plugin"
if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://get.docker.com | sh
fi
systemctl enable --now docker

echo "==> [2/4] Trusting insecure local registry at ${REGISTRY_HOST}:5000"
cat >/etc/docker/daemon.json <<EOF
{
  "insecure-registries": ["${REGISTRY_HOST}:5000"]
}
EOF
systemctl restart docker

echo "==> [3/4] Adding vagrant user to the docker group"
usermod -aG docker vagrant

echo "==> [4/4] Hardening firewall (default deny incoming; allow SSH + 80/tcp)"
ufw --force reset >/dev/null
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw allow 22/tcp
ufw allow 80/tcp
ufw --force enable
ufw status verbose
