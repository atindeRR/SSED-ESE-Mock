# Lab 2 - Container Image Publishing and VM Deployment (Local Registry + VirtualBox)

Result: **5/5 PASS** - logs: `evidence/lab2/verify-lab2.log`, `evidence/lab2/vm-evidence.log`, `evidence/lab2/deploy-vm.log`.

## Implementation

### Local registry on the host

```bash
docker run -d -p 5000:5000 --name local-registry --restart unless-stopped registry:2
docker tag postgres:16-alpine localhost:5000/ssed-postgres:16-alpine
docker tag redis:7-alpine localhost:5000/ssed-redis:7-alpine
docker push localhost:5000/ssed-frontend:1.0.0
docker push localhost:5000/ssed-backend:1.0.0
docker push localhost:5000/ssed-postgres:16-alpine
docker push localhost:5000/ssed-redis:7-alpine
curl http://localhost:5000/v2/_catalog
```

The frontend and backend images were built by Compose in Lab 1 with registry-style names (`localhost:5000/ssed-frontend:1.0.0`, `localhost:5000/ssed-backend:1.0.0`), so they only needed a push.

### Ubuntu VM on VirtualBox

- VM name: `ssed-lab2-vm`; disk on `D:\MOCKSSED\vms\ssed-lab2-vm` (20 GB); 2 vCPU, 2048 MB RAM.
- Base image: official Ubuntu 24.04 cloud image OVA (`noble-server-cloudimg-amd64.ova`).
- Networking:
  - NIC1: NAT (`10.0.2.15`) for internet access during cloud-init package install.
  - NIC2: Host-Only `VirtualBox Host-Only Ethernet Adapter`, static IP `192.168.56.150/24`, MAC `08:00:27:aa:bb:02`.
- Cloud-init (`vm/cloud-init/user-data`): creates user `ubuntu` with SSH key `~/.ssh/ssed_vm_key.pub`, installs `docker.io`, `docker-compose-v2` and `curl`, writes `/etc/docker/daemon.json` with insecure registries `192.168.56.1:5000`, `10.0.2.2:5000`, `localhost:5000`, adds `ubuntu` to the `docker` group, and runs UFW:
  - `ufw default deny incoming`, `ufw default allow outgoing`
  - `ufw allow OpenSSH`, `ufw allow 80/tcp`
  - `ufw --force enable`
- Files: `vm/cloud-init/meta-data`, `vm/cloud-init/network-config` (static IP on NIC2 MAC), `vm/create-vm.sh` (import + configure VM), `vm/deploy-vm.sh` (wait for cloud-init, scp compose files and `init.sql`, run compose on the VM).

### Deployment on the VM

`vm/docker-compose.vm.yml`:
- `frontend`: `${HOST_IP}:5000/ssed-frontend:1.0.0`, published only on `80:80`.
- `backend`: `${HOST_IP}:5000/ssed-backend:1.0.0`, no host ports.
- `postgres`: `${HOST_IP}:5000/ssed-postgres:16-alpine`, mounts `init.sql`, no host ports.
- `redis`: `${HOST_IP}:5000/ssed-redis:7-alpine`, no host ports.
- Uses the same user-defined bridge network and health-gated dependencies as Lab 1.

`verify.env` was updated with real values:

```
VM_PUBLIC_IP="192.168.56.150"
VM_SSH_USER="ubuntu"
VM_SSH_KEY="/c/Users/HP/.ssh/ssed_vm_key"
```

## Commands used

```bash
# create seed ISO (genisoimage on WSL Ubuntu as a build tool) and VM
"/c/Program Files/Oracle/VirtualBox/VBoxManage.exe" import D:\MOCKSSED\vm-assets\noble.ova \
  --vsys 0 --vmname ssed-lab2-vm --basefolder 'D:\MOCKSSED\vms' --cpus 2 --memory 2048
# modifyvm: NIC1 NAT, NIC2 Host-Only, MACs; attach seed.iso to IDE; startvm --type headless

# deploy from the host
VM_IP=192.168.56.150 HOST_REGISTRY_IP=192.168.56.1 bash vm/deploy-vm.sh

# verify
./verify.sh -c verify.env --suite lab2 -v > evidence/lab2/verify-lab2.log 2>&1
```

## Verification checks

| Test | Check | Result |
| :--- | :--- | :--- |
| TC2.1 | Image references use registry + SemVer tags (not `:latest`) | PASS |
| TC2.2 | OCI manifests for frontend and backend exist in registry | PASS |
| TC2.3 | VM endpoint `http://192.168.56.150/` returns HTTP 200 with real content | PASS |
| TC2.4 | Restricted ports 3000, 3001, 5432, 6379 are closed on the VM | PASS |
| TC2.5 | SSH audit shows the published frontend image running on the VM | PASS |

## Written Question: End-to-end steps to move a locally built image to a running state on a remote VM

1. Build the image locally with a version tag: `docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend`.
2. Run a registry (here `registry:2` on `localhost:5000`). Add the registry address to `insecure-registries` if it uses plain HTTP.
3. Push the image: `docker push localhost:5000/ssed-frontend:1.0.0`.
4. On the VM, configure the host registry address as an insecure registry (the VM cannot use the host's `localhost`), then pull the image from the host IP: `docker pull 192.168.56.1:5000/ssed-frontend:1.0.0`.
5. Prepare the runtime configuration: environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), database init script, Compose file or run commands, and a user-defined network.
6. Start the stack in detached mode: `docker compose up -d` (only publish port 80 on the VM).
7. Configure the firewall: allow SSH and port 80 only; keep backend, PostgreSQL and Redis unpublished.
8. Verify from the host: `curl http://192.168.56.150/` and `curl http://192.168.56.150/health`.
9. (Optional automation) push new version tags, pull them on the VM and restart the stack for updates.
