# TaskFlow (SSED-ESE-Mock) — DevOps Practical Submission

End-to-end localhost DevOps deployment, orchestration, IaC, release management, and observability for the **TaskFlow** application (React + Express + PostgreSQL + Redis).

## Folder Contents

- `README.md` — Setup and execution guide (this file)
- `configuration-explanations.md` — Detailed explanation of all configurations across Labs 1–6
- `conceptual-answers.md` — Written answers to all conceptual questions from Labs 1–6
- `reports/` — Automated verification outputs (`report.json`, `junit.xml`, `verify-all-output.txt`, `lab3-destroy.log`)
- `screenshots/` — Captured live browser screenshots and checklist for any additional terminal captures

## Prerequisites (macOS Apple Silicon / Localhost)

- Docker Desktop (Docker Engine + Docker Compose v2)
- GNU Bash ≥ 4.3 (`brew install bash`) and GNU `coreutils` for `timeout` (`brew install coreutils`)
- `jq`, `curl`, `ab`
- Multipass (`brew install --cask multipass`)
- Terraform (`brew tap hashicorp/tap && brew install hashicorp/tap/terraform`)
- Minikube & `kubectl` (`brew install minikube`)
- Helm v3+ (`brew install helm`)
- `promtool` (`brew install prometheus`)

## Execution Summary by Lab

### 1. Prepare Environment
```bash
cp .env.example .env
# Replace POSTGRES_PASSWORD, DATABASE_URL password, and JWT_SECRET with local random secrets
chmod +x verify.sh
```

### 2. Lab 1 — Docker Compose & Nginx Reverse Proxy
```bash
docker compose up -d --build
./verify.sh -c verify.env --suite lab1 --strict -v
```
- Access UI: `http://127.0.0.1:80`
- Health check: `http://127.0.0.1:80/health`

### 3. Lab 2 — Local Docker Registry & Multipass Ubuntu VM
> On macOS where AirPlay Receiver occupies port `5000`, the local registry runs on `localhost:5001` (configured in `verify.env`).
```bash
docker run -d -p 5001:5000 --restart=unless-stopped --name local-registry registry:2
docker tag ssed-frontend:1.0.0 localhost:5001/ssed-frontend:1.0.0
docker tag ssed-backend:1.0.0 localhost:5001/ssed-backend:1.0.0
docker push localhost:5001/ssed-frontend:1.0.0
docker push localhost:5001/ssed-backend:1.0.0

multipass launch 24.04 --name taskflow-vm --cpus 2 --memory 2G --disk 10G
# Inside VM: install docker.io & ufw, configure insecure-registries for <HOST_IP>:5001,
# allow OpenSSH + 80/tcp in ufw, pull images, and run postgres, redis, backend, frontend (-p 80:80)
./verify.sh -c verify.env --suite lab2 --strict -v
```

### 4. Lab 3 — Terraform (Local Docker Provider)
```bash
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply
terraform -chdir=./terraform plan -detailed-exitcode   # exit code 0 = zero drift
terraform -chdir=./terraform destroy 2>&1 | tee ./terraform/destroy.log
# Set TF_EXPECT_DESTROYED=true in verify.env
./verify.sh -c verify.env --suite lab3 --strict -v
```

### 5. Lab 4 — Kubernetes (Minikube)
```bash
minikube start --driver=docker --cpus=2 --memory=3072
minikube image load localhost:5001/ssed-frontend:1.0.0
minikube image load localhost:5001/ssed-backend:1.0.0
kubectl create secret generic taskflow-secrets --from-env-file=.env
kubectl apply -f ./k8s
kubectl port-forward svc/ssed-frontend-svc 8081:80
./verify.sh -c verify.env --suite lab4 --allow-destructive --strict -v
```

### 6. Lab 5 — Helm Release Lifecycle
```bash
helm lint --strict ./helm/ssed-makeup
minikube image load localhost:5001/ssed-frontend:2.0.0
helm install ssed-release ./helm/ssed-makeup -n ssed-lab5 --create-namespace --set image.tag=1.0.0 --wait
helm upgrade ssed-release ./helm/ssed-makeup -n ssed-lab5 --set image.tag=2.0.0 --wait
helm rollback ssed-release 1 -n ssed-lab5 --wait
helm history ssed-release -n ssed-lab5
helm uninstall ssed-release -n ssed-lab5 --wait
./verify.sh -c verify.env --suite lab5 --allow-destructive --strict -v
```

### 7. Lab 6 — Prometheus & Grafana Monitoring
```bash
promtool check rules ./monitoring/alerts.yml
docker compose -f ./monitoring/docker-compose.yml up -d
ab -n 300 -c 10 http://127.0.0.1:80/health
./verify.sh -c verify.env --suite lab6 --strict -v
```
- Prometheus: `http://127.0.0.1:9090`
- Grafana: `http://127.0.0.1:3000` (`admin` / `admin`)

### 8. Full End-to-End Verification
```bash
./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
```
