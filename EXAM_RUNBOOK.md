# Exam-Day Runbook — SSED ESE Mock (TaskFlow)

All six labs are complete and verified at 100%. This runbook brings the whole
environment back after a reboot and runs the final grading suite.

---

## 1. One-time setup already done (nothing to redo)

| Component | Where | Status |
| --- | --- | --- |
| Lab 1 — Compose + Nginx | `docker-compose.yml`, `frontend/Dockerfile`, `backend/Dockerfile`, `frontend/nginx.conf` | verified 18/18 |
| Lab 2 — Registry + VM | `vm/` (Vagrant + VirtualBox VM `SSED-ESE-Mock-taskflow`, IP `192.168.56.20`), `deploy/docker-compose.vm.yml`, `local-registry` container | verified 12/12 |
| Lab 3 — Terraform | `terraform/` (network + volume + postgres + redis + api + web on host port 8090) | verified 15/15 |
| Lab 4 — Kubernetes | `k8s/` manifests on minikube profile `ssed` (3 frontend replicas, NodePort 30080) | verified 20/20 |
| Lab 5 — Helm | `helm/ssed-makeup` (release lifecycle verified; v2.0.0 UI image pushed to registry) | verified 18/18 |
| Lab 6 — Observability | `monitoring/` (Prometheus :9090, Grafana :3000 admin/admin, node-exporter, cAdvisor, 3 alert rules, 5-panel dashboard) | verified 17/17 |
| Written answers | `ANSWERS.md` | all labs |
| Tools | `tools/` (terraform 1.17.3, minikube 1.39.0, helm 3.17.3, jq) — gitignored, local only | ready |

## 2. Bring-up after reboot (order matters)

```bash
# from the repo root: D:\Dekstop (D Drive)\SSED-ESE-Mock
export PATH="$PWD/tools:$PATH"          # run in Git Bash, or prefix each command

# 1) Docker Desktop (registry + all host containers) — start the app, then wait:
docker start local-registry
docker compose up -d                                     # Lab 1 stack
docker compose -f monitoring/docker-compose.monitoring.yml up -d   # Lab 6 stack

# 2) Lab 2 VM (VirtualBox) — resume or boot:
cd vm && vagrant up && cd ..
#    (if it was suspended: vagrant resume)
#    VM IP is stable: 192.168.56.20 — no verify.env change needed

# 3) Terraform stack (Lab 3) — state tracks live resources:
terraform -chdir=./terraform apply -auto-approve   # only if containers are gone
curl http://localhost:8090                          # expect HTTP 200

# 4) Kubernetes (Lab 4/5):
minikube -p ssed start --driver=docker
kubectl get pods          # all ssed-* pods return automatically (images kept on node)
```

## 3. Run the full grading suite

```bash
export PATH="$PWD/tools:$PATH"
./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
```

Notes:
* `--allow-destructive` runs the live Pod-chaos test (Lab 4) and the Helm
  sandbox lifecycle (Lab 5) — both verified working.
* `--strict` passes: every Dockerfile base image is pinned and `.gitignore`
  protects Terraform state.
* Docker Desktop must be running before the suite (Lab 2 TC2.2 scrapes the
  registry; Lab 6 needs Prometheus/Grafana up).

## 4. Quick sanity checks before the demo

| Lab | Check | Expected |
| --- | --- | --- |
| 1 | `curl http://localhost/api/tasks` | `{"error":"Authentication required"}` (API live through Nginx) |
| 2 | `curl http://192.168.56.20` | TaskFlow UI (HTTP 200) |
| 3 | `curl http://localhost:8090` + `terraform -chdir=./terraform output` | UI 200 + `app_url`/`container_ip` |
| 4 | `kubectl get pods` | 3/3 `ssed-frontend-*` Ready |
| 5 | `helm list` | empty (lifecycle ends with uninstall) |
| 6 | `curl http://localhost:9090/api/v1/targets` | 4 targets `up`; Grafana at http://localhost:3000 (admin/admin) |

## 5. Troubleshooting seen during setup

* **VM boot hang (VirtualBox):** Core Isolation (VBS) keeps Hyper-V active, so
  VirtualBox runs in NEM mode. Close WSL/Docker during first boot, keep the VM
  at 4 vCPUs (already configured in `vm/Vagrantfile`), retry `vagrant up`.
* **WSL IP changes on reboot:** irrelevant for grading — the VM uses the fixed
  host-only IP 192.168.56.20.
* **`minikube image load` after rebuilding images:** re-run
  `minikube -p ssed image load localhost:5000/ssed-frontend:2.0.0` (and 1.0.0)
  after any rebuild.
