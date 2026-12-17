# Lab 2: Container Registry & Local VM Deployment

## Configuration Files
- Local registry: `registry:2` on `localhost:5000` (`ssed-frontend:1.0.0`, `ssed-backend:1.0.0`)
- `vm/Vagrantfile` (VirtualBox `ubuntu/jammy64` VM `taskflow-vm`, `192.168.56.50`, UFW allowing `OpenSSH` and `80/tcp` only)
- `vm/docker-compose.yml` (deploys pulled registry images with internal backend, PostgreSQL, and Redis ports unpublished)
- `verify.env` (`VM_PUBLIC_IP="192.168.56.50"`, `VM_SSH_USER="ubuntu"`, `VM_RESTRICTED_PORTS="3000,3001,4000,5432,6379"`)

## Verification Output (`./verify.sh -c verify.env --suite lab2 -v`)
```text
[PASS] TC2.1..TC2.5 — 5 / 5 passed | 12 / 12 points
```

## Screenshots
- `screenshots/Lab2/vm_taskflow_ui.png`
- `screenshots/Lab2/registry_catalog.png`

## Written Answer

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. Build and tag the container images locally with an explicit semantic version pointing to the registry (avoiding `:latest`).
2. Push the versioned images to the container registry (`localhost:5000/ssed-frontend:1.0.0`, `localhost:5000/ssed-backend:1.0.0`).
3. Provision the remote Ubuntu VM, install Docker Engine and Docker Compose, and configure `ufw` to permit only SSH and port `80`.
4. Configure `/etc/docker/daemon.json` on the VM with `insecure-registries` restricted to the reachable host registry address (`10.0.2.2:5000`) and restart Docker.
5. Copy `docker-compose.yml`, `init.sql`, and runtime environment variables (`.env`, excluded from Git) to the VM, pull the images, and start the containers with `docker compose up -d` without publishing internal backend/database ports.
6. Verify external HTTP access on port `80` and confirm restricted internal ports remain unreachable.
