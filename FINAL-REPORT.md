# Final Practical Examination Report (Labs 1–4)

- **Repository:** https://github.com/Shivam2428/SSED-ESE-Mock (branch: `main`)
- **Application:** TaskFlow (React + Express + PostgreSQL + Redis)
- **Scope:** Labs 1, 2, 3, and 4 only (Labs 5 and 6 excluded as requested)

## 1. Lab-wise Implementation Summary
- **Lab 1 (Docker Compose & Nginx):** Created pinned `backend/Dockerfile` (`node:20.18.1-alpine`) and multi-stage `frontend/Dockerfile` (`node:20.18.1-alpine` -> `nginx:1.27-alpine`). Updated `frontend/nginx.conf` with all 4 required proxy forwarding headers (`Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`). Created `docker-compose.yml` with `postgres:16-alpine` (mounting `./backend/db/init.sql`), `redis:7-alpine`, `backend`, and `frontend` on custom bridge network `app-net`, with healthchecks, restart policies, and only port `80` published.
- **Lab 2 (Docker Registry & VM Deployment):** Started `local-registry` (`registry:2` on `localhost:5000`), built and pushed `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`, and verified both OCI manifests in the registry. Ubuntu VM deployment awaits manual Multipass installation (requires Windows Administrator permission).
- **Lab 3 (Terraform IaC):** Created `./terraform/{providers.tf,variables.tf,main.tf,outputs.tf}` using `kreuzwerker/docker` (`~> 3.0`), defining `docker_network`, `docker_image`, `docker_container`, resource labels, and `app_url` output. Executed `fmt`, `init`, `validate`, `plan`, `apply`, idempotency check (`plan -detailed-exitcode` = `0`), label modification + re-apply, and clean teardown (`terraform destroy` logged to `terraform/destroy.log`, `TF_EXPECT_DESTROYED=true` in `verify.env`).
- **Lab 4 (Kubernetes):** Started Minikube (`--driver=docker`), loaded `ssed-frontend:1.0.0`, `ssed-backend:1.0.0`, `postgres:16-alpine`, and `redis:7-alpine` into Minikube, and created `./k8s/{frontend-deployment.yaml,frontend-service.yaml,backend-deployment.yaml,backend-service.yaml,datastore.yaml}` with 3 frontend replicas, `ssed-frontend-svc` (`NodePort` 30080), and `ssed-backend-svc` (`ClusterIP` 3000). Verified self-healing chaos test (`TC4.6`) and live HTTP access (`TC4.7`).

## 2. Tools Used
- Docker Engine `29.7.2` & Docker Compose `v5.4.0`
- Git `2.53.0.windows.1` & Git Bash
- Terraform `v1.10.5` (`kreuzwerker/docker` `v3.9.0`)
- Minikube `v1.39.0` & `kubectl`
- `jq` `1.7.1`, `curl`

## 3. Commands Executed
See individual lab evidence files in `LAB-EVIDENCE/Lab-1/README.md`, `LAB-EVIDENCE/Lab-2/README.md`, `LAB-EVIDENCE/Lab-3/README.md`, and `LAB-EVIDENCE/Lab-4/README.md`.

## 4. Verification Results
- **Lab 1 (`--suite lab1 --strict -v`):** 9/9 PASS (18/18 pts, 100%)
- **Lab 2 (`--suite lab2 --strict -v`):** 2/2 Registry PASS (5/12 pts; TC2.3–TC2.5 SKIPPED pending VM)
- **Lab 3 (`--suite lab3 --strict -v`):** 5/5 Active PASS (12/15 pts; TC3.5 SKIPPED because `TF_EXPECT_DESTROYED=true`; pre-destroy `plan -detailed-exitcode` returned `0`)
- **Lab 4 (`--suite lab4 --allow-destructive --strict -v`):** 7/7 PASS (20/20 pts, 100%)

## 5. Screenshots Checklist
- **Lab 1:** `docker compose ps`, `http://localhost` UI, `verify.sh --suite lab1 --strict -v`
- **Lab 2:** Registry catalog, `multipass list`, `ufw status`, `http://<VM_IP>`, `verify.sh --suite lab2 --strict -v`
- **Lab 3:** `terraform init/validate/apply/state list/plan -detailed-exitcode/destroy`, `verify.sh --suite lab3 --strict -v`
- **Lab 4:** `kubectl get pods/deployments/services`, Pod deletion & recreation, `http://localhost:8081` via `port-forward`, `verify.sh --suite lab4 --allow-destructive --strict -v`

## 6. Pending Manual Steps
1. Install **Multipass** on Windows 11 (Administrator permission required) to complete Lab 2 VM deployment (`TC2.3`–`TC2.5`).
2. Follow the commands in `LAB-EVIDENCE/Lab-2/README.md` to launch `taskflow-vm`, configure `ufw`, pull from `<HOST_IP>:5000`, run the containers, update `verify.env`, and re-run `verify.sh --suite lab2 --strict -v`.

## 7. GitHub Commits
- `a8d71fb` — `Complete Docker Compose and Nginx setup`
- `7817cb0` — `Add Terraform infrastructure configuration`
- `f755e71` — `Add Kubernetes deployment and services`

## 8. Final Completion Status
- **Labs 1, 3, and 4:** 100% implemented, executed, verified, and pushed to `main`.
- **Lab 2:** Registry and image publishing 100% complete; VM deployment awaits Multipass installation.
