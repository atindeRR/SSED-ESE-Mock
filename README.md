# TaskFlow – End-to-End DevOps Implementation

**Course:** AI316B – Software System Engineering and DevOps  
**Base Application:** [atindeRR/SSED-ESE-Mock](https://github.com/atindeRR/SSED-ESE-Mock)  
**Application:** TaskFlow (React + Express.js + PostgreSQL + Redis)

---

## 1. Project Introduction

TaskFlow is a full-stack task management application completed with an end-to-end, production-style local DevOps pipeline across six practical labs:

1. **Lab 1:** Multi-container Dockerization & Nginx reverse proxy (`docker-compose.yml`).
2. **Lab 2:** Versioned container image publishing to a local OCI registry & isolated Ubuntu VM deployment with UFW firewall rules.
3. **Lab 3:** Declarative Infrastructure as Code (IaC) provisioning, state management, idempotency verification, and teardown via Terraform.
4. **Lab 4:** Container orchestration on Kubernetes (Minikube) with multi-replica scaling, internal `ClusterIP` service discovery, `NodePort` exposure, and Pod self-healing.
5. **Lab 5:** Parameterized Helm chart packaging (`helm/ssed-makeup/`) and full release lifecycle (`install` → `upgrade` → defect simulation → `rollback` → `uninstall`).
6. **Lab 6:** Full observability stack with Prometheus, Grafana, Node Exporter, cAdvisor, alerting rules, a 5-panel dashboard, and live incident simulation.

---

## 2. Architecture Overview

### End-to-End Application Flow

```text
User (Browser / Client)
  │
  ▼
Nginx Reverse Proxy (Port 80 in container / 8088 on host)
  ├──► /         ──► React Frontend (Vite static bundle)
  └──► /api/*    ──► Express Backend (Node.js ESM, internal port 3000)
  └──► /health           │
                         ├──► PostgreSQL 16 (internal port 5432, persistent storage)
                         └──► Redis 7       (internal port 6379, 30s task cache)
```

### Architecture by Lab

| Lab | Architecture Summary |
| :--- | :--- |
| **Lab 1 (Docker & Nginx)** | 4 containers (`frontend`, `backend`, `postgres`, `redis`) on custom bridge network `app-net`. Only `frontend` (`8088:80`) is host-exposed; `backend`, `postgres`, and `redis` remain internal. |
| **Lab 2 (Registry & VM)** | Host OCI registry (`registry:2.8.3` at `localhost:5050`) serves `ssed-frontend:1.0.0` & `ssed-backend:1.0.0` to a VirtualBox Ubuntu 22.04 VM (`192.168.56.50`), with UFW permitting only `OpenSSH` and `80/tcp`. |
| **Lab 3 (Terraform)** | `kreuzwerker/docker` + `hashicorp/random` provisions `docker_network`, `docker_image`, `random_password`, and 4 `docker_container` resources with labels and endpoint outputs (`app_url`). |
| **Lab 4 (Kubernetes)** | Minikube cluster running `ssed-frontend` (3 replicas, `NodePort` `30080`), `ssed-backend-svc` (`ClusterIP` `3000`), `postgres` (`ClusterIP` `5432`), and `redis` (`ClusterIP` `6379`). |
| **Lab 5 (Helm)** | Reusable Helm chart (`helm/ssed-makeup/`) driving `image.repository`, `image.tag`, `replicaCount`, `service.port`, and cluster-DNS-aware Nginx `ConfigMap`. |
| **Lab 6 (Monitoring)** | `ssed-prometheus` (`9090`), `ssed-grafana` (`3001:3000`), `ssed-node-exporter` (`9100`), and `ssed-cadvisor` (`8085:8080`) attached to `ssed-ese-mock_app-net` scraping `backend:3000/metrics`. |

---

## 3. Technology Stack

- **Application:** React 18, Vite 5, Node.js 20, Express 4, PostgreSQL 16 (`postgres:16-alpine`), Redis 7 (`redis:7-alpine`)
- **Containers & Proxy:** Docker Engine (`29.5.2`), Docker Compose (`v5.1.3`), Nginx (`nginx:1.27-alpine`), OCI Registry (`registry:2.8.3`)
- **Virtualization & IaC:** VirtualBox (`7.2.6`), Vagrant (`2.4.9`), `ubuntu/jammy64` (Ubuntu 22.04), UFW, Terraform (`v1.16.5`, `kreuzwerker/docker`)
- **Orchestration & Packaging:** Minikube (`v1.39.0`, Kubernetes `v1.37.0`), `kubectl` (`v1.34.1`), Helm (`v4.3.3`)
- **Observability:** Prometheus (`prom/prometheus:v2.54.1`), Grafana (`grafana/grafana:11.2.2`), Node Exporter (`prom/node-exporter:v1.8.2`), cAdvisor (`gcr.io/cadvisor/cadvisor:v0.49.1`)
- **Verification:** `verify.sh` (`v2.3.0-localhost`), GNU Bash (`5.2.37`), `curl`, `jq` (`1.8.2`)

---

## 4. Project Directory Structure

```text
SSED-ESE-Mock/
├── .env.example
├── .gitignore
├── docker-compose.yml
├── verify.env
├── verify.sh
├── backend/
│   ├── .dockerignore
│   ├── Dockerfile
│   ├── package.json
│   ├── db/
│   │   └── init.sql
│   └── src/
│       ├── app.js
│       ├── auth.js
│       ├── config.js
│       ├── db.js
│       ├── metrics.js
│       ├── redis.js
│       └── server.js
├── frontend/
│   ├── .dockerignore
│   ├── Dockerfile
│   ├── index.html
│   ├── nginx.conf
│   ├── package.json
│   ├── vite.config.js
│   └── src/
│       ├── main.jsx
│       └── style.css
├── vm/
│   ├── .gitignore
│   ├── Vagrantfile
│   └── deploy.sh
├── terraform/
│   ├── .terraform.lock.hcl
│   ├── destroy.log
│   ├── main.tf
│   ├── outputs.tf
│   ├── variables.tf
│   └── versions.tf
├── k8s/
│   ├── backend.yaml
│   ├── frontend.yaml
│   ├── postgres.yaml
│   └── redis.yaml
├── helm/
│   └── ssed-makeup/
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│           ├── _helpers.tpl
│           ├── configmap.yaml
│           ├── deployment.yaml
│           └── service.yaml
└── monitoring/
    ├── alerts.yml
    ├── docker-compose.yml
    ├── prometheus.yml
    └── grafana/
        ├── dashboards/
        │   └── taskflow-observability.json
        └── provisioning/
            ├── dashboards/
            │   └── dashboards.yml
            └── datasources/
                └── prometheus.yml
```

---

## 5. Installation & Prerequisites

1. **Clone and prepare `.env`:**
   ```bash
   git clone https://github.com/atindeRR/SSED-ESE-Mock.git
   cd SSED-ESE-Mock
   cp .env.example .env
   ```
   *(Never commit `.env`, `.terraform/`, `*.tfstate*`, or `.vagrant/`.)*
2. **Required CLI tools:** Docker Desktop (with Compose v2), Git Bash (or Bash 4.3+), `jq`, `curl`, `ssh`, Terraform `>= 1.6`, VirtualBox + Vagrant (or Multipass), `kubectl`, Minikube, and Helm v3+.
3. **Host Port Map Used in This Environment:**
   - `8088`: Lab 1 Nginx Reverse Proxy (`NGINX_URL="http://127.0.0.1:8088"`) — avoids Windows `HTTP.sys` on `80` and Oracle XE on `8080`.
   - `5050`: Lab 2 Local Registry (`localhost:5050`) — avoids existing `notes-api` on `5000`.
   - `8089`: Lab 3 Terraform ephemeral frontend (destroyed after verification).
   - `30080`: Lab 4 Kubernetes `NodePort` (`ssed-frontend-svc`).
   - `3001`: Lab 6 Grafana (`3001:3000`, `GRAFANA_URL="http://127.0.0.1:3001"`) — keeps host port `3000` closed for Lab 1's `TC1.7` isolation check.
   - `9090`: Lab 6 Prometheus (`PROMETHEUS_URL="http://127.0.0.1:9090"`).
   - `9100`: Lab 6 Node Exporter.
   - `8085`: Lab 6 cAdvisor (`8085:8080`).

---

## 6. Lab-Wise Implementation & Commands Used

### Lab 1: Docker & Nginx Reverse Proxy
- Created pinned [backend/Dockerfile](backend/Dockerfile) (`node:20-alpine`) and multi-stage [frontend/Dockerfile](frontend/Dockerfile) (`node:20-alpine` → `nginx:1.27-alpine`).
- Added `X-Forwarded-For` and `X-Forwarded-Proto` directives to [frontend/nginx.conf](frontend/nginx.conf).
- Defined [docker-compose.yml](docker-compose.yml) with `postgres:16-alpine`, `redis:7-alpine`, `backend`, and `frontend` on custom bridge network `app-net`, with healthchecks, `depends_on`, and `restart: unless-stopped`. Only `frontend` publishes a host port (`8088:80`).

```bash
docker compose up -d --build --wait
docker compose ps
./verify.sh -c verify.env --suite lab1 --strict -v
```

### Lab 2: Local Docker Registry & Ubuntu VM
- Launched `registry:2.8.3` (`local-registry`) on `5050:5000` and pushed `localhost:5050/ssed-frontend:1.0.0` and `localhost:5050/ssed-backend:1.0.0`.
- Provisioned an Ubuntu 22.04 VM (`192.168.56.50`) via [vm/Vagrantfile](vm/Vagrantfile) and [vm/deploy.sh](vm/deploy.sh) with Docker, `insecure-registries: ["192.168.56.1:5050"]`, and UFW (`OpenSSH`, `80/tcp`).

```bash
docker run -d --restart unless-stopped -p 5050:5000 --name local-registry registry:2.8.3
docker push localhost:5050/ssed-frontend:1.0.0
docker push localhost:5050/ssed-backend:1.0.0
cd vm && vagrant up && vagrant ssh -c "tr -d '\r' < /vagrant/deploy.sh | bash"
./verify.sh -c verify.env --suite lab2 --strict -v
```

### Lab 3: Terraform IaC
- Created [terraform/versions.tf](terraform/versions.tf), [variables.tf](terraform/variables.tf), [main.tf](terraform/main.tf), and [outputs.tf](terraform/outputs.tf) using `kreuzwerker/docker` and `hashicorp/random`.
- Verified `fmt`, `init`, `validate`, `plan`, `apply`, `output`, `state list`, idempotency (`plan -detailed-exitcode` = `0`), label modification (`environment=staging`), and clean `destroy` (logged to [terraform/destroy.log](terraform/destroy.log), with `TF_EXPECT_DESTROYED=true`).

```bash
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform output
terraform -chdir=./terraform plan -detailed-exitcode
terraform -chdir=./terraform destroy -auto-approve 2>&1 | tee ./terraform/destroy.log
./verify.sh -c verify.env --suite lab3 --strict -v
```

### Lab 4: Kubernetes (Minikube)
- Created [k8s/postgres.yaml](k8s/postgres.yaml), [k8s/redis.yaml](k8s/redis.yaml), [k8s/backend.yaml](k8s/backend.yaml), and [k8s/frontend.yaml](k8s/frontend.yaml).
- Loaded all images into Minikube (`imagePullPolicy: IfNotPresent`), deployed 3 `ssed-frontend` replicas behind `NodePort` `ssed-frontend-svc` (`30080`), internal `ClusterIP` services (`ssed-backend-svc`, `postgres`, `redis`), and verified self-healing Pod deletion.

```bash
minikube start --driver=docker --cpus=2 --memory=2048
minikube image load localhost:5050/ssed-frontend:1.0.0
minikube image load localhost:5050/ssed-backend:1.0.0
minikube image load postgres:16-alpine
minikube image load redis:7-alpine
kubectl apply -f ./k8s
kubectl get pods,svc
kubectl describe deployment ssed-frontend
./verify.sh -c verify.env --suite lab4 --allow-destructive --strict -v
```

### Lab 5: Helm Chart Lifecycle
- Created [helm/ssed-makeup/](helm/ssed-makeup/) with parameterized `image.repository`, `image.tag`, `replicaCount`, and `service.port`, plus cluster-DNS-aware Nginx template.
- Built, pushed, and loaded `localhost:5050/ssed-frontend:2.0.0` into Minikube, ran `helm lint --strict`, and executed install (`1.0.0`) → upgrade (`2.0.0`) → defect simulation (`defect-bad-tag`) → rollback to Revision 1 → history → uninstall.

```bash
docker build -t localhost:5050/ssed-frontend:2.0.0 ./frontend
docker push localhost:5050/ssed-frontend:2.0.0
minikube image load localhost:5050/ssed-frontend:2.0.0
helm lint --strict ./helm/ssed-makeup
helm install ssed-release ./helm/ssed-makeup -n helm-demo --create-namespace --set image.tag=1.0.0 --wait
helm upgrade ssed-release ./helm/ssed-makeup -n helm-demo --set image.tag=2.0.0 --wait
helm rollback ssed-release 1 -n helm-demo --wait
helm history ssed-release -n helm-demo
helm uninstall ssed-release -n helm-demo --wait
./verify.sh -c verify.env --suite lab5 --allow-destructive --strict -v
```

### Lab 6: Prometheus & Grafana Observability
- Deployed [monitoring/docker-compose.yml](monitoring/docker-compose.yml) (`prom/prometheus:v2.54.1`, `grafana/grafana:11.2.2`, `prom/node-exporter:v1.8.2`, `gcr.io/cadvisor/cadvisor:v0.49.1`) on `ssed-ese-mock_app-net`.
- Configured [monitoring/prometheus.yml](monitoring/prometheus.yml) and [monitoring/alerts.yml](monitoring/alerts.yml) (`HighResponseLatency`, `TaskFlowBackendDown`, `HighHttp5xxErrorRate`) + 5-panel [taskflow-observability.json](monitoring/grafana/dashboards/taskflow-observability.json).
- Verified `promtool check rules` and simulated a backend outage (`docker compose stop backend`), confirming `TaskFlowBackendDown` transitioned to `firing` before restoring `backend`.

```bash
docker compose -f ./monitoring/docker-compose.yml up -d
docker exec ssed-prometheus promtool check rules /etc/prometheus/alerts.yml
./verify.sh -c verify.env --suite lab6 --strict -v
```

---

## 7. Verification Results

Executed full strict verification across all 6 labs:

```bash
./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
```

| Suite | Result | Score | Notes |
| :--- | :--- | :--- | :--- |
| **Lab 1** (`TC1.1`–`TC1.9`) | 9 Passed, 0 Failed | **18 / 18** | Verified bridge network, DNS, Nginx headers, and backend isolation (`127.0.0.1:3000` closed) |
| **Lab 2** (`TC2.1`–`TC2.5`) | 5 Passed, 0 Failed | **12 / 12** | Registry manifests, VM HTTP `200`, UFW port scan, SSH `docker ps` audit |
| **Lab 3** (`TC3.1`–`TC3.6`) | 5 Passed, 1 Skipped | **12 / 15** | `TC3.5` skipped because `TF_EXPECT_DESTROYED=true` after clean teardown (`15/15` passed in live mode prior to `destroy`) |
| **Lab 4** (`TC4.1`–`TC4.7`) | 7 Passed, 0 Failed | **20 / 20** | Includes live Pod chaos deletion recovery and `port-forward` HTTP test |
| **Lab 5** (`TC5.1`–`TC5.6`) | 6 Passed, 0 Failed | **18 / 18** | Includes `helm lint --strict`, templating, and live install/upgrade/rollback/uninstall |
| **Lab 6** (`TC6.1`–`TC6.5`) | 5 Passed, 0 Failed | **17 / 17** | 4 UP targets, 3 alert rules, Prometheus datasource, 5-panel Grafana dashboard |
| **Total** | **37 Passed, 0 Failed, 1 Skipped** | **97 / 100 (97%)** | Artifacts generated: `report.json`, `junit.xml` (git-ignored) |

---

## 8. Troubleshooting Notes

- **Port Collisions on Windows Host:** Port `80` (`HTTP.sys`), `8080` (Oracle XE), and `5000` (`notes-api`) were already occupied on the host. Mapped Lab 1 Nginx to `8088`, Lab 2 registry to `5050`, and Grafana to `3001:3000` (so `127.0.0.1:3000` remains closed for Lab 1 `TC1.7` isolation testing during `--suite all`).
- **VirtualBox on Windows 11 Hyper-V NEM:** `ubuntu/jammy64` stalled on boot with 2 vCPUs and KVM paravirtualization under NEM; configuring `vb.cpus = 1` and `--paravirt-provider none` resolved booting reliably.
- **Helm Ephemeral Namespace Nginx Startup:** The default `frontend/nginx.conf` uses static upstream `backend:3000`, which crashes Nginx at startup in isolated namespaces where `backend` does not exist. Adding a Helm `ConfigMap` with Kubernetes cluster DNS `resolver` (`kube-dns.kube-system.svc.cluster.local`) and variable `proxy_pass` resolves upstreams lazily.
- **Git Bash Path Translation (`curl`):** Passing `MSYS_NO_PATHCONV=1` breaks MinGW `curl -o /tmp/...` writes in `verify.sh` on Windows; run `verify.sh` in standard Git Bash without `MSYS_NO_PATHCONV=1`.

---

## 9. Screenshots Checklist

Capture these real terminal/browser views from your live environment:
1. **Lab 1:** `docker compose ps` (all healthy), TaskFlow UI at `http://127.0.0.1:8088` showing `redis-cache`, and `--suite lab1` scorecard.
2. **Lab 2:** `http://localhost:5050/v2/_catalog`, VM `docker ps` + `sudo ufw status`, browser at `http://192.168.56.50`, and `--suite lab2` scorecard.
3. **Lab 3:** `terraform apply`, `terraform output`, `terraform plan -detailed-exitcode`, `terraform destroy`, and `--suite lab3` scorecard.
4. **Lab 4:** `kubectl get pods,svc`, `kubectl describe deployment ssed-frontend`, and `--suite lab4` scorecard.
5. **Lab 5:** `helm lint --strict`, `helm history ssed-release`, and `--suite lab5` scorecard.
6. **Lab 6:** Prometheus targets (`http://127.0.0.1:9090/targets`), firing alert during outage (`http://127.0.0.1:9090/alerts`), Grafana 5-panel dashboard (`http://127.0.0.1:3001`), and `--suite lab6` / `--suite all` scorecard.

---

## 10. Learning Outcomes

- Isolating multi-tier web applications with Docker user-defined bridge networks and Nginx reverse proxy headers.
- Building immutable, pinned, SemVer-tagged container images and distributing them across host/VM boundaries with UFW firewall hardening.
- Managing container infrastructure declaratively, testing idempotency, and verifying clean teardowns with Terraform.
- Operating stateless and stateful workloads on Kubernetes with self-healing Deployments, `ClusterIP`/`NodePort` Services, and parameterized Helm releases.
- Instrumenting applications and infrastructure with Prometheus, PromQL alerts, cAdvisor, Node Exporter, and Grafana dashboards.
