#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <host-registry-address> <version-tag>" >&2
  exit 2
fi
registry_host=$1
version=$2
docker_bin=${DOCKER_BIN:-/usr/bin/docker}

sudo apt-get update
sudo apt-get install -y docker.io
sudo systemctl enable --now docker
vm_docker_user=${LAB_VM_USER:-${SUDO_USER:-ubuntu}}
if id "$vm_docker_user" >/dev/null 2>&1; then
  sudo usermod -aG docker "$vm_docker_user"
fi
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw --force enable

# The host-side registry address must be reachable from the VM. Configure it
# before pulling if it is not already in the VM's daemon configuration.
sudo install -d -m 0755 /etc/docker
if [[ -f /etc/docker/daemon.json ]]; then
  sudo cp /etc/docker/daemon.json /etc/docker/daemon.json.bak
fi
printf '{"insecure-registries":["%s"]}\n' "$registry_host" | sudo tee /etc/docker/daemon.json >/dev/null
sudo systemctl restart docker

sudo "$docker_bin" pull "$registry_host/ssed-frontend:$version"
sudo "$docker_bin" pull "$registry_host/ssed-backend:$version"
sudo "$docker_bin" network create taskflow-net 2>/dev/null || true
sudo "$docker_bin" volume create taskflow-postgres-data >/dev/null
sudo "$docker_bin" rm -f taskflow-frontend taskflow-backend taskflow-postgres taskflow-redis >/dev/null 2>&1 || true
cat > /var/tmp/taskflow-init.sql <<'SQL'
CREATE TABLE IF NOT EXISTS users (id SERIAL PRIMARY KEY, name VARCHAR(100) NOT NULL, email VARCHAR(255) UNIQUE NOT NULL, password_hash TEXT NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW());
CREATE TABLE IF NOT EXISTS tasks (id SERIAL PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, title VARCHAR(200) NOT NULL, description TEXT NOT NULL DEFAULT '', status VARCHAR(20) NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'In Progress', 'Completed')), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW());
CREATE INDEX IF NOT EXISTS idx_tasks_user_id ON tasks(user_id);
SQL
sudo "$docker_bin" run -d --name taskflow-postgres --restart unless-stopped --network taskflow-net \
  -e POSTGRES_DB=taskflow -e POSTGRES_USER=taskflow_user -e POSTGRES_PASSWORD=change_this_db_password \
  -v /var/tmp/taskflow-init.sql:/docker-entrypoint-initdb.d/init.sql:ro \
  -v taskflow-postgres-data:/var/lib/postgresql/data postgres:16.6-alpine
sudo "$docker_bin" run -d --name taskflow-redis --restart unless-stopped --network taskflow-net redis:7.4.2-alpine
sudo "$docker_bin" run -d --name taskflow-backend --restart unless-stopped --network taskflow-net \
  -e DATABASE_URL=postgresql://taskflow_user:change_this_db_password@taskflow-postgres:5432/taskflow \
  -e REDIS_URL=redis://taskflow-redis:6379 -e JWT_SECRET=replace_with_a_long_random_secret \
  "$registry_host/ssed-backend:$version"
sudo "$docker_bin" run -d --name taskflow-frontend --restart unless-stopped --network taskflow-net \
  -p 80:80 "$registry_host/ssed-frontend:$version" \
  sh -c "sed -i 's|http://backend:3000|http://taskflow-backend:3000|g' /etc/nginx/conf.d/default.conf && exec nginx -g 'daemon off;'"
sudo "$docker_bin" ps
