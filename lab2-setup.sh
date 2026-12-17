#!/usr/bin/env bash
set -eu
cd ~/ssed-lab2
sudo usermod -aG docker vagrant
if ! sudo test -e /etc/docker/daemon.json; then
  sudo mkdir -p /etc/docker
  echo '{"insecure-registries":["192.168.56.1:5000"]}' | sudo tee /etc/docker/daemon.json >/dev/null
  sudo systemctl restart docker
fi
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable
if [ ! -e .env ]; then
  umask 077
  printf 'POSTGRES_PASSWORD=%s\nJWT_SECRET=%s\n' "$(openssl rand -hex 24)" "$(openssl rand -hex 32)" > .env
fi
sudo docker compose -f compose.lab2.yaml pull --quiet frontend backend
