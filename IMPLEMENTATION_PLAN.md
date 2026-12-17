# TaskFlow (`SSED-ESE-Mock`) — Complete Implementation Plan & Checklist

## 1. Repository Analysis Summary

### Architecture Overview
- **Frontend**: React 18 + Vite 5 SPA (`frontend/`), built to static assets and served via Nginx (`frontend/nginx.conf`), proxying `/api/` and `/health` to `http://backend:3000`.
- **Backend**: Node.js ES Modules + Express (`backend/src/`), exposing:
  - `GET /health` — checks PostgreSQL (`SELECT 1`) and Redis (`PING`)
  - `GET /metrics` — Prometheus text format (`http_requests_total`, `http_request_duration_seconds_*`)
  - `POST /api/auth/register`, `POST /api/auth/login` — bcrypt + JWT (`8h` expiry)
  - `GET/POST/PATCH/DELETE /api/tasks` — PostgreSQL CRUD with 30s Redis cache (`tasks:user:<id>`)
- **Database**: PostgreSQL 16 (`backend/db/init.sql` creates `users` and `tasks` tables + `idx_tasks_user_id`).
- **Cache**: Redis 7.

### Repository Gap Audit
| File / Component | Status | Notes |
| :--- | :--- | :--- |
| `backend/src/*`, `backend/package.json`, `backend/db/init.sql` | Complete | No lockfile intentionally; use `npm install`. |
| `frontend/src/*`, `frontend/package.json`, `frontend/vite.config.js` | Complete | No lockfile intentionally; use `npm install`. |
| `frontend/nginx.conf` | Incomplete | Missing `X-Forwarded-For` and `X-Forwarded-Proto` headers required by Lab 1 (`TC1.8`). |
| `.env` | Missing | Create from `.env.example` with generated credentials & `JWT_SECRET` (gitignored). |
| `backend/Dockerfile`, `frontend/Dockerfile` | Missing | Must use pinned base image tags (required by `--strict` in `TC1.1`). |
| `docker-compose.yml` | Missing | Root Compose file with user-defined bridge network, healthchecks, volumes, restart policies. |
| `terraform/` | Missing | Lab 3 IaC files (`*.tf`) using `kreuzwerker/docker` provider. |
| `k8s/` | Missing | Lab 4 manifests (`ssed-frontend`, `ssed-frontend-svc`, `ssed-backend-svc`, DB/Redis). |
| `helm/ssed-makeup/` | Missing | Lab 5 Helm chart with `image.tag`, `replicaCount`, `service.port` parameterization. |
| `monitoring/` | Missing | Lab 6 Prometheus config, `alerts.yml`, Grafana provisioning & dashboard JSON. |
| `verify.env` | Needs Update | Update `VM_PUBLIC_IP`, `VM_SSH_USER`, `VM_SSH_KEY`, and Lab 3/4/5/6 settings as needed. |

---

## 2. Phase-by-Phase Implementation Checklist

### Phase 1: Repository Analysis
- [x] Inspect directory layout, `README.md`, `verify.sh`, `verify.env`, `.env.example`, `.gitignore`
- [x] Inspect all backend and frontend source files
- [x] Verify Git status, branch (`main`), and remote (`origin`)
- [x] Document implementation checklist (`IMPLEMENTATION_PLAN.md`)

### Phase 2: System Audit & Dependency Installation
- [ ] Verify OS, CPU, RAM, disk, virtualization, WSL2 (`Ubuntu`), and Docker Desktop
- [ ] Configure Docker `daemon.json` with `insecure-registries` (`localhost:5000`, `host.docker.internal:5000`) and WSL2 integration
- [ ] Install/verify missing tools in WSL2 Ubuntu: `jq`, `nodejs` (LTS), `terraform` (v1.9+), `helm` (v3+), `kubectl`, `kind` (or `minikube`), `nginx`, load generator (`ab`/`hey`), `promtool`
- [ ] Verify VirtualBox / Vagrant / Multipass for Lab 2 VM
- [ ] Record full hardware/software audit in `SYSTEM_AUDIT.md`

### Phase 3: Application & Security Audit
- [ ] Run `npm install` and `npm audit` in `backend/` and `frontend/`
- [ ] Create `.env` from `.env.example` with strong generated PostgreSQL password and `JWT_SECRET`
- [ ] Validate `.gitignore` protects `.env`, `node_modules/`, `.terraform/`, `*.tfstate`, `report.json`, `junit.xml`, and SSH keys

### Phase 4: Lab Implementation & Verification

#### Lab 1: Docker Compose, Networking & Nginx (18 pts — TC1.1 to TC1.9)
- [ ] Create pinned multi-stage `backend/Dockerfile` and `frontend/Dockerfile` (`TC1.1`, `--strict`)
- [ ] Update `frontend/nginx.conf` with all 4 `proxy_set_header` directives (`Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`) (`TC1.8`)
- [ ] Create `docker-compose.yml` with `app-net` (`driver: bridge`), `postgres`, `redis`, `backend` (no host `ports:`), `frontend` (port `80:80`, `depends_on`, `restart: unless-stopped`) (`TC1.2`, `TC1.3`)
- [ ] Launch stack, test register/login/tasks/DB/Redis/metrics, verify DNS and port isolation (`TC1.4`–`TC1.7`, `TC1.9`)
- [ ] Run `verify.sh --suite lab1 -v`, capture evidence, commit Lab 1

#### Lab 2: Local Registry & VM Deployment (12 pts — TC2.1 to TC2.5)
- [ ] Start `registry:2` on `localhost:5000`
- [ ] Build & push `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0` (`TC2.1`, `TC2.2`)
- [ ] Provision Ubuntu VM (VirtualBox / Multipass), configure SSH key auth and `ufw` (allow 22, 80 only) (`TC2.4`)
- [ ] Install Docker inside VM, configure `<HOST_IP>:5000` in VM `insecure-registries`, pull images & run TaskFlow stack (only port 80 published) (`TC2.3`, `TC2.5`)
- [ ] Update `verify.env` (`VM_PUBLIC_IP`, `VM_SSH_USER`, `VM_SSH_KEY`), run `verify.sh --suite lab2 -v`, capture evidence, commit Lab 2

#### Lab 3: Terraform Infrastructure as Code (15 pts — TC3.1 to TC3.6)
- [ ] Create `terraform/` (`providers.tf`, `variables.tf`, `main.tf`, `outputs.tf`, `.gitignore` check) with `kreuzwerker/docker` (`TC3.1`–`TC3.4`)
- [ ] Run `terraform fmt -recursive`, `terraform init`, `terraform validate`, `terraform plan`, `terraform apply`
- [ ] Verify idempotency (`terraform plan -detailed-exitcode` = 0), perform label modification & re-apply (`TC3.5`)
- [ ] Run `terraform destroy` saving `./terraform/destroy.log`, set `TF_EXPECT_DESTROYED=true` in `verify.env` (`TC3.6`)
- [ ] Run `verify.sh --suite lab3 -v`, capture evidence, commit Lab 3

#### Lab 4: Kubernetes Deployment & Service (20 pts — TC4.1 to TC4.7)
- [ ] Provision local Kind (or Minikube) cluster and load `localhost:5000/ssed-frontend:1.0.0` & `localhost:5000/ssed-backend:1.0.0`
- [ ] Create `k8s/` manifests: ConfigMap, Secret, Postgres/Redis Deployments+Services, `ssed-backend` Deployment+`ClusterIP` Service (`ssed-backend-svc`), `ssed-frontend` Deployment (`replicas: 3`, probes, resources)+`NodePort` Service (`ssed-frontend-svc`, `nodePort: 30080`) (`TC4.1`–`TC4.5`)
- [ ] Apply manifests, verify health, test chaos pod deletion self-healing (`TC4.6`) and HTTP access (`TC4.7`)
- [ ] Run `verify.sh --suite lab4 --allow-destructive -v`, capture evidence, commit Lab 4

#### Lab 5: Helm Release Management (18 pts — TC5.1 to TC5.6)
- [ ] Build and push `localhost:5000/ssed-frontend:2.0.0` (with visible UI version change) and load `1.0.0` + `2.0.0` into K8s cluster
- [ ] Create `helm/ssed-makeup/` (`Chart.yaml`, `values.yaml`, `templates/`) parameterized on `image.tag`, `replicaCount`, `service.port` without hardcoded namespace (`TC5.1`, `TC5.2`)
- [ ] Execute manual `helm install`, `upgrade`, `rollback`, `uninstall` and save outputs as evidence
- [ ] Run `verify.sh --suite lab5 --allow-destructive -v` (`TC5.3`–`TC5.6`), capture evidence, commit Lab 5

#### Lab 6: Prometheus, Grafana & Observability (17 pts — TC6.1 to TC6.5)
- [ ] Create `monitoring/prometheus.yml`, `monitoring/alerts.yml` (latency + downtime/5xx rules), and Grafana provisioning (`datasource` + 4+ panel dashboard JSON)
- [ ] Deploy Prometheus (`9090`), Grafana (`3000`), Node Exporter (`9100`), cAdvisor (`8085`) joined to Lab 1 Compose network
- [ ] Verify targets UP, PromQL queries, alert rules, Grafana health/datasource/dashboard (`TC6.1`–`TC6.5`)
- [ ] Run load/incident simulation (`ab`/`hey`) to trigger pending/firing alert, test with `REQUIRE_FIRING_ALERT=true`
- [ ] Run `verify.sh --suite lab6 -v`, capture evidence, commit Lab 6

### Phase 6 & 7: Full Verification & Final Deliverables
- [ ] Run `bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml` -> Target: **38/38 PASS, 100/100**
- [ ] Complete `SYSTEM_AUDIT.md`, `LAB_EXECUTION_GUIDE.md`, `WRITTEN_ANSWERS.md`, `TROUBLESHOOTING.md`, `VIVA_PREPARATION.md`, `FINAL_REPORT.md`
- [ ] Organize `evidence/` per lab (logs + screenshots/UI verification)
- [ ] Final clean Git commit check (no secrets/state/node_modules)
