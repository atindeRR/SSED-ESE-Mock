# TaskFlow (SSED-ESE-Mock) - DevOps Lab Documentation

Course: AI316B - Software System Engineering and DevOps
Application: TaskFlow (React + Express.js + PostgreSQL + Redis)
Environment: 100% localhost (Windows 11 + Docker Desktop + VirtualBox + Minikube + WSL2 tools)

Repository (fork): https://github.com/Sunny6ara/SSED-ESE-Mock
Upstream (not modified): https://github.com/atindeRR/SSED-ESE-Mock

## 1. What was built

Six labs were completed on top of the original TaskFlow source code. `verify.sh` and `README.md` are unchanged.

| Lab | Topic | Main files | Verification |
| :--- | :--- | :--- | :--- |
| Lab 1 | Docker Compose, bridge network, Nginx reverse proxy | `backend/Dockerfile`, `frontend/Dockerfile`, `frontend/nginx.conf`, `docker-compose.yml` | 9/9 PASS |
| Lab 2 | Local registry `localhost:5000` + Ubuntu VM on VirtualBox | `vm/cloud-init/*`, `vm/create-vm.sh`, `vm/deploy-vm.sh`, `vm/docker-compose.vm.yml` | 5/5 PASS |
| Lab 3 | Terraform IaC with `kreuzwerker/docker` | `terraform/main.tf`, `terraform/variables.tf`, `terraform/outputs.tf`, `terraform/destroy.log` | 6/6 live PASS; after destroy 5 PASS + 1 SKIP (TC3.5 by design) |
| Lab 4 | Kubernetes Deployment, Service, self-healing | `k8s/01-secret.yaml` ... `k8s/06-frontend.yaml` | 7/7 PASS |
| Lab 5 | Helm chart + release lifecycle | `helm/ssed-makeup/` | 6/6 PASS |
| Lab 6 | Prometheus, Grafana, Node Exporter, cAdvisor | `monitoring/` | 5/5 PASS |

Full suite: `report.json` (JSON result) and `junit.xml` (JUnit result) at the repository root. The terminal transcript is `evidence/final-verify.log`.

## 2. Running services and URLs

| Service | URL | Notes |
| :--- | :--- | :--- |
| Lab 1 TaskFlow via Nginx | http://127.0.0.1/ | Docker Compose stack on network `repo_app-net` |
| Lab 2 TaskFlow on VM | http://192.168.56.150/ | VirtualBox VM `ssed-lab2-vm`, user `ubuntu`, SSH key `~/.ssh/ssed_vm_key` |
| Lab 4 Kubernetes | `kubectl port-forward svc/ssed-frontend-svc 8081:80` | NodePort 30080 on the cluster; pods in namespace `default` |
| Local Docker registry | http://localhost:5000/v2/_catalog | Images: `ssed-frontend:1.0.0`, `ssed-frontend:2.0.0`, `ssed-backend:1.0.0`, `ssed-postgres:16-alpine`, `ssed-redis:7-alpine` |
| Prometheus | http://127.0.0.1:9090 | Targets: prometheus, backend, node-exporter, cadvisor (all UP) |
| Grafana | http://127.0.0.1:3000 | Login `admin` / `admin`; dashboard `TaskFlow Overview` (5 panels) |
| Node Exporter | http://127.0.0.1:9100/metrics | Host metrics |
| cAdvisor | http://127.0.0.1:8085 | Container metrics (container port 8080) |

## 3. Prerequisites installed for this run

Existing: Git, Node.js 24, Docker Desktop 29.7.2 (Compose v5.4.0), kubectl 1.36.1, VirtualBox 7.2.14, OpenSSH, curl, Python 3.12.

Added on the local machine (no admin install needed):

- Tools in `C:\Users\HP\Desktop\MOCKSSED\tools`: `jq` 1.7.1, `helm` 3.16.4, `terraform` 1.9.8, `minikube` 1.39.0, `promtool` 2.55.1.
- VirtualBox Ubuntu 24.04 cloud image OVA and cloud-init seed ISO in `D:\MOCKSSED\vm-assets`.
- Minikube profile data in `D:\MOCKSSED\minikube`.

Large assets were kept on D: to leave C: space free.

## 4. How to run everything again

```bash
# Tools and Minikube home (Git Bash on Windows)
export PATH="/c/Users/HP/Desktop/MOCKSSED/tools:$PATH"
export MINIKUBE_HOME='D:\MOCKSSED\minikube'
cd /c/Users/HP/Desktop/MOCKSSED/repo

# Lab 1
docker compose up -d --build

# Lab 2
docker start local-registry
"/c/Program Files/Oracle/VirtualBox/VBoxManage.exe" startvm ssed-lab2-vm --type headless
VM_IP=192.168.56.150 HOST_REGISTRY_IP=192.168.56.1 bash vm/deploy-vm.sh

# Lab 3 (destroyed at the end; re-apply if needed)
terraform -chdir=./terraform init
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform destroy -auto-approve

# Lab 4
minikube start --driver=docker --cpus=2 --memory=2200
for img in localhost:5000/ssed-frontend:1.0.0 localhost:5000/ssed-frontend:2.0.0 \
           localhost:5000/ssed-backend:1.0.0 postgres:16-alpine redis:7-alpine; do
  minikube image load "$img"
done
kubectl apply -f k8s/

# Lab 6
docker compose -f monitoring/docker-compose.yml up -d

# Verification
./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v
```

## 5. Documentation index

- [lab1.md](lab1.md) - Docker Compose and Nginx reverse proxy (with written answers)
- [lab2.md](lab2.md) - Local registry and VirtualBox VM deployment (with written answer)
- [lab3.md](lab3.md) - Terraform infrastructure as code (with written answers)
- [lab4.md](lab4.md) - Kubernetes Deployment and Service (with written answer)
- [lab5.md](lab5.md) - Helm chart and release lifecycle (with written answer)
- [lab6.md](lab6.md) - Prometheus and Grafana monitoring (with written answers)
- [architecture.md](architecture.md) - Architecture diagrams
- [troubleshooting.md](troubleshooting.md) - Problems hit and fixes
- [viva.md](viva.md) - Viva questions with easy answers
- [execution-guide.md](execution-guide.md) - Step-by-step complete execution guide
- `../evidence/` - Actual logs per lab and manual screenshot instructions

## 6. Notes and deviations

- Lab 2 uses VirtualBox (allowed by the README) because Multipass is not installed. The VM is a real Ubuntu 24.04 cloud image, not WSL.
- The VM pulls all four images from the host registry at `192.168.56.1:5000`. PostgreSQL and Redis were mirrored into the local registry because Docker Hub pulls from inside the VM failed with a TLS/HTTP proxy error.
- In Lab 3 the stack was destroyed after verification, so `TF_EXPECT_DESTROYED=true` in `verify.env`. The live run passed 6/6; after destroy TC3.5 is skipped by design.
- Lab 6 Node Exporter mounts `/` read-only without `rslave`, because Docker Desktop does not support mount propagation.
- Dummy lab-only passwords are stored in `k8s/01-secret.yaml`, `helm/ssed-makeup/values.yaml`, `vm/deploy.env` and `docker-compose.yml` defaults. They are not real secrets. `.env`, SSH keys, Terraform state and `.terraform/` are not tracked by Git.
- `k8s/01-secret.yaml`, `helm/ssed-makeup/templates/secret.yaml` and `vm/deploy.env` use clearly marked local dummy values only.
