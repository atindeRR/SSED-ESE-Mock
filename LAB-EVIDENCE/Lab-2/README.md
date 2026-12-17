# Lab 2 Evidence: Docker Registry and Local VM Deployment

**Status:** Registry & Image Publishing Completed (TC2.1–TC2.2 PASS); Ubuntu VM Deployment Pending Multipass Installation (`TC2.3–TC2.5` SKIP)

## Configuration File References
- [frontend/Dockerfile](../../frontend/Dockerfile)
- [backend/Dockerfile](../../backend/Dockerfile)
- [verify.env](../../verify.env) (`REGISTRY_FRONTEND_IMAGE`, `REGISTRY_BACKEND_IMAGE`, `VM_PUBLIC_IP`, `VM_SSH_USER`, `VM_SSH_KEY`)

## Commands Executed
```powershell
docker run -d -p 5000:5000 --name local-registry registry:2
docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend
docker build -t localhost:5000/ssed-backend:1.0.0 ./backend
docker push localhost:5000/ssed-frontend:1.0.0
docker push localhost:5000/ssed-backend:1.0.0
Invoke-RestMethod -Uri http://localhost:5000/v2/_catalog
```
Verification command:
```bash
bash verify.sh -c verify.env --suite lab2 --strict -v
```

## Actual Verification Results
- **Registry Catalog:** `{"repositories":["ssed-backend","ssed-frontend"]}`
- **TC2.1:** PASS (2/2) — Image references follow registry + SemVer tagging (`1.0.0`)
- **TC2.2:** PASS (3/3) — OCI manifests pullable from `localhost:5000`
- **TC2.3–TC2.5:** SKIPPED — Waiting for Multipass Ubuntu VM (`VM_PUBLIC_IP`, `VM_SSH_USER`, `VM_SSH_KEY` not yet configured)

## Pending Manual Steps (After Multipass Installation)
1. Install Multipass on Windows 11 (requires Administrator permission) and restart terminal.
2. Launch Ubuntu VM and install Docker inside it:
   ```powershell
   multipass launch --name taskflow-vm --cpus 2 --memory 2G --disk 10G
   multipass exec taskflow-vm -- sudo apt-get update
   multipass exec taskflow-vm -- sudo apt-get install -y docker.io
   multipass exec taskflow-vm -- sudo usermod -aG docker ubuntu
   ```
3. Configure UFW inside the VM:
   ```powershell
   multipass exec taskflow-vm -- sudo ufw allow OpenSSH
   multipass exec taskflow-vm -- sudo ufw allow 80/tcp
   multipass exec taskflow-vm -- sudo ufw --force enable
   ```
4. Configure `/etc/docker/daemon.json` inside the VM with `{"insecure-registries": ["<HOST_IP>:5000"]}` and restart Docker (`sudo systemctl restart docker`).
5. Pull images and run `postgres:16-alpine`, `redis:7-alpine`, `ssed-backend:1.0.0`, and `ssed-frontend:1.0.0` (publishing ONLY port `80:80`).
6. Update `VM_PUBLIC_IP`, `VM_SSH_USER="ubuntu"`, and `VM_SSH_KEY` in `verify.env`, then run `bash verify.sh -c verify.env --suite lab2 --strict -v`.

## Screenshot Checklist
- [x] Local registry `localhost:5000` running and images pushed (`ssed-frontend:1.0.0`, `ssed-backend:1.0.0`)
- [ ] `multipass list` showing `taskflow-vm` IP
- [ ] `sudo ufw status` inside VM showing only `OpenSSH` and `80/tcp`
- [ ] Browser showing TaskFlow UI at `http://<VM_PUBLIC_IP>`
- [ ] `verify.sh --suite lab2 --strict -v` 12/12 PASS

## Written Answer (Simple English)

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build and Tag with a Version:** Build the application image locally and tag it with the registry address and a semantic version (e.g., `localhost:5000/ssed-frontend:1.0.0`), avoiding `:latest`.
2. **Push to a Container Registry:** Start or connect to a container registry (`registry:2` on port `5000` or Docker Hub) and run `docker push` so the image layers and manifest are stored centrally.
3. **Prepare the Remote VM:** Provision the Ubuntu VM, install Docker Engine, configure `ufw` to allow only SSH (`22`) and HTTP (`80`), and configure `insecure-registries` if pulling from a plain-HTTP registry.
4. **Pull and Run on the VM:** SSH into the VM, create a Docker bridge network, start PostgreSQL and Redis without host-published ports, run `docker pull` for the backend and frontend images, and start them with `DATABASE_URL`, `REDIS_URL`, and `JWT_SECRET`—publishing only port `80` on the frontend Nginx container.
5. **Verify:** Open `http://<VM_PUBLIC_IP>` from the host and confirm restricted ports (`3000`, `5432`, `6379`) are unreachable externally.
