# Lab Execution Guide — TaskFlow (`SSED-ESE-Mock`)

Run all bash commands from the repository root inside **WSL2 Ubuntu** (`/mnt/c/Users/Anshika/Downloads/ssed-ese-mock/SSED-ESE-Mock`), with Docker Desktop running.

---

## Pre-Lab Environment Setup

```bash
cd /mnt/c/Users/Anshika/Downloads/ssed-ese-mock/SSED-ESE-Mock
cp .env.example .env
# Edit .env to set strong POSTGRES_PASSWORD, matching DATABASE_URL, and JWT_SECRET
chmod +x verify.sh
```

Ensure Docker Desktop `daemon.json` includes:
```json
{
  "insecure-registries": ["localhost:5000", "host.docker.internal:5000"]
}
```

---

## Lab 1: Docker Compose, Custom Bridge Network & Nginx Reverse Proxy

```mermaid
flowchart LR
  Client["Host Browser / curl :80"] --> Nginx["frontend (Nginx 1.27)\n/ & /api/ & /health"]
  Nginx -->|Docker DNS: backend:3000| Backend["backend (Express API :3000 internal)"]
  Backend -->|Docker DNS: postgres:5432| PG[("postgres:16-alpine")]
  Backend -->|Docker DNS: redis:6379| Redis[("redis:7-alpine")]
  subgraph "taskflow-app-net (user-defined bridge)"
    Nginx
    Backend
    PG
    Redis
  end
```

### Execution Commands
```bash
docker compose up -d --build
docker compose ps
curl -fsS http://127.0.0.1/health
./verify.sh -c verify.env --suite lab1 --strict -v
```

---

## Lab 2: Local Registry (`:5000`) & VirtualBox Ubuntu VM Deployment

```mermaid
flowchart LR
  Host["Host WSL2 / Docker"] -->|docker push| Reg["local-registry (:5000)"]
  VM["Ubuntu VM (192.168.56.50)\nUFW: allow 22, 80"] -->|docker pull 192.168.56.1:5000| Reg
  HostBrowser["Host curl / SSH"] -->|":80 allowed / 3000,5432,6379 blocked"| VM
```

### Execution Commands
```bash
# 1. Start local registry on host port 5000
docker run -d --restart unless-stopped -p 5000:5000 --name local-registry registry:2

# 2. Tag and push versioned images
docker tag ssed-frontend:1.0.0 localhost:5000/ssed-frontend:1.0.0
docker tag ssed-backend:1.0.0 localhost:5000/ssed-backend:1.0.0
docker push localhost:5000/ssed-frontend:1.0.0
docker push localhost:5000/ssed-backend:1.0.0

# 3. Boot & provision VirtualBox Ubuntu VM (from PowerShell in vm/)
# vagrant up

# 4. SSH into VM, pull from 192.168.56.1:5000, and launch stack
ssh -i ~/.ssh/taskflow_vm_ed25519 ubuntu@192.168.56.50
# Inside VM: run postgres, redis, backend (internal), frontend (-p 80:80)

# 5. Verify from WSL2
curl -fsS http://192.168.56.50/health
./verify.sh -c verify.env --suite lab2 --strict -v
```

---

## Lab 3: Terraform Infrastructure as Code (`./terraform`)

```mermaid
flowchart TD
  TF["Terraform CLI v1.17.3"] -->|kreuzwerker/docker + hashicorp/random| Engine["Docker Engine"]
  Engine --> Net["docker_network: taskflow-tf-net"]
  Engine --> Vol["docker_volume: taskflow-tf-pgdata"]
  Engine --> C1["taskflow-tf-postgres"]
  Engine --> C2["taskflow-tf-redis"]
  Engine --> C3["taskflow-tf-backend"]
  Engine --> C4["taskflow-tf-frontend (127.0.0.1:8088 -> 80)"]
```

### Execution Commands
```bash
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform state list
terraform -chdir=./terraform output

# Idempotency check (must return exit code 0)
terraform -chdir=./terraform plan -detailed-exitcode

# Modification & Teardown demonstration
terraform -chdir=./terraform apply -auto-approve -var="environment_tag=lab3-iac-modified"
terraform -chdir=./terraform destroy -auto-approve 2>&1 | tee ./terraform/destroy.log

# Restore live resources (with TF_EXPECT_DESTROYED=false)
terraform -chdir=./terraform apply -auto-approve
./verify.sh -c verify.env --suite lab3 --strict -v
```

---

## Lab 4: Kubernetes Deployment & Service (`./k8s`)

```mermaid
flowchart LR
  User["Host :30080 / port-forward"] --> FESvc["Service: ssed-frontend-svc\n(NodePort 30080 -> 80)"]
  FESvc --> FE["Deployment: ssed-frontend (3 Replicas)"]
  FE -->|http://ssed-backend-svc:3000| BESvc["Service: ssed-backend-svc (ClusterIP :3000)"]
  BESvc --> BE["Deployment: ssed-backend (1 Replica)"]
  BE --> PGSvc["Service: postgres (:5432)"]
  BE --> RedisSvc["Service: redis (:6379)"]
```

### Execution Commands
```bash
kind create cluster --name taskflow --config kind-config.yaml
kind load docker-image localhost:5000/ssed-frontend:1.0.0 localhost:5000/ssed-backend:1.0.0 --name taskflow
# For multi-arch base images if needed:
# docker save --platform linux/amd64 postgres:16-alpine | docker exec -i taskflow-control-plane ctr --namespace=k8s.io images import --platform linux/amd64 -
# docker save --platform linux/amd64 redis:7-alpine | docker exec -i taskflow-control-plane ctr --namespace=k8s.io images import --platform linux/amd64 -

kubectl apply -f ./k8s
kubectl rollout status deployment/ssed-frontend --timeout=120s
kubectl get pods,svc,endpoints
curl -fsS http://127.0.0.1:30080/health

# Chaos self-healing & verification
./verify.sh -c verify.env --suite lab4 --allow-destructive --strict -v
```

---

## Lab 5: Helm Chart Release Lifecycle (`./helm/ssed-makeup`)

```mermaid
flowchart LR
  V1["helm install (1.0.0)\nRevision 1"] --> V2["helm upgrade --atomic (2.0.0)\nRevision 2"]
  V2 --> V3["helm rollback 1 (1.0.0)\nRevision 3 (monotonic)"]
  V3 --> Clean["helm uninstall\n0 orphans"]
```

### Execution Commands
```bash
docker build --build-arg VITE_APP_VERSION=2.0.0 -t localhost:5000/ssed-frontend:2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
kind load docker-image localhost:5000/ssed-frontend:2.0.0 --name taskflow

helm lint --strict ./helm/ssed-makeup
helm template ssed-test ./helm/ssed-makeup --set image.tag=verify-tag-999 --set replicaCount=7 --set service.port=18443

kubectl create namespace helm-demo
helm install ssed-release ./helm/ssed-makeup -n helm-demo --set image.tag=1.0.0 --wait --timeout 90s
helm upgrade ssed-release ./helm/ssed-makeup -n helm-demo --set image.tag=2.0.0 --atomic --wait --timeout 90s
helm history ssed-release -n helm-demo
helm rollback ssed-release 1 -n helm-demo --wait --timeout 90s
helm history ssed-release -n helm-demo
helm uninstall ssed-release -n helm-demo --wait
kubectl delete namespace helm-demo

./verify.sh -c verify.env --suite lab5 --allow-destructive --strict -v
```

---

## Lab 6: Prometheus, Grafana & Alerting (`./monitoring`)

```mermaid
flowchart LR
  BE["backend:3000/metrics"] --> Prom["Prometheus (:9090)\n+ alerts.yml"]
  NE["node-exporter (:9100)"] --> Prom
  CA["cadvisor (:8085 -> 8080)"] --> Prom
  Prom -->|Datasource uid=prometheus| Graf["Grafana (:3030 -> 3000)\n6-Panel Dashboard"]
```

### Execution Commands
```bash
docker run --rm --entrypoint promtool -v "$PWD/monitoring/alerts.yml:/etc/prometheus/alerts.yml:ro" prom/prometheus:v2.55.1 check rules /etc/prometheus/alerts.yml
docker compose -f monitoring/docker-compose.yml up -d

# Load test
ab -n 300 -c 10 http://127.0.0.1/health

# Incident simulation
docker compose stop backend
# Wait ~25s for TaskFlowBackendDown alert to fire, verify /api/v1/alerts
docker compose start backend

./verify.sh -c verify.env --suite lab6 --strict -v
```

---

## Full Automated End-to-End Verification

```bash
bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
```
