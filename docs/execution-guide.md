# Complete Project Execution Guide

This guide lists every stage in order, with the actual commands used on this machine. Run from Git Bash on Windows in `C:\Users\HP\Desktop\MOCKSSED\repo` unless stated.

## 0. One-time setup

```bash
# CLI tools on PATH for every shell
export PATH="/c/Users/HP/Desktop/MOCKSSED/tools:$PATH"
export MINIKUBE_HOME='D:\MOCKSSED\minikube'

# Local application .env (not committed)
cat > .env <<'EOF'
POSTGRES_DB=taskflow
POSTGRES_USER=taskflow_user
POSTGRES_PASSWORD=TaskFlow_Local_Db_Pass_2026
DATABASE_URL=postgresql://taskflow_user:TaskFlow_Local_Db_Pass_2026@postgres:5432/taskflow
REDIS_URL=redis://redis:6379
JWT_SECRET=TaskFlow_Local_Jwt_Secret_Change_Me_2026_0123456789
PORT=3000
EOF

chmod +x verify.sh
```

Tools in `C:\Users\HP\Desktop\MOCKSSED\tools`: `jq.exe`, `helm.exe`, `terraform.exe`, `minikube.exe`, `promtool.exe`.
VM files: `D:\MOCKSSED\vm-assets` (OVA, seed ISO) and `D:\MOCKSSED\vms\ssed-lab2-vm`.

## 1. Lab 1 - Compose + Nginx

```bash
docker compose config --quiet
docker compose up -d --build
curl -i http://127.0.0.1/            # 200, Server: nginx/1.27.3
curl http://127.0.0.1/health         # {"status":"ok","postgres":"ok","redis":"ok"}
./verify.sh -c verify.env --suite lab1 -v > evidence/lab1/verify-lab1.log 2>&1
```

Expected: 9/9 PASS.

## 2. Lab 2 - Local registry + VirtualBox VM

```bash
# registry + images
docker run -d -p 5000:5000 --name local-registry --restart unless-stopped registry:2
docker push localhost:5000/ssed-frontend:1.0.0
docker push localhost:5000/ssed-backend:1.0.0
docker tag postgres:16-alpine localhost:5000/ssed-postgres:16-alpine
docker tag redis:7-alpine localhost:5000/ssed-redis:7-alpine
docker push localhost:5000/ssed-postgres:16-alpine
docker push localhost:5000/ssed-redis:7-alpine

# VM (already created; start it if stopped)
"/c/Program Files/Oracle/VirtualBox/VBoxManage.exe" showvminfo ssed-lab2-vm --machinereadable | grep VMState
"/c/Program Files/Oracle/VirtualBox/VBoxManage.exe" startvm ssed-lab2-vm --type headless

# deploy from host to VM
VM_IP=192.168.56.150 HOST_REGISTRY_IP=192.168.56.1 bash vm/deploy-vm.sh

# verify
curl -s http://192.168.56.150/health
./verify.sh -c verify.env --suite lab2 -v > evidence/lab2/verify-lab2.log 2>&1
```

Expected: 5/5 PASS. `verify.env`: `VM_PUBLIC_IP="192.168.56.150"`, `VM_SSH_USER="ubuntu"`, `VM_SSH_KEY="/c/Users/HP/.ssh/ssed_vm_key"`.

To recreate the VM from scratch: build the seed ISO from `vm/cloud-init/*` (genisoimage, volume label `cidata`) into `D:\MOCKSSED\vm-assets\seed.iso`, place `noble.ova` in `D:\MOCKSSED\vm-assets`, then run `VM_NAME=ssed-lab2-vm bash vm/create-vm.sh` (adjust the disk resize lines if needed).

## 3. Lab 3 - Terraform

```bash
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform plan -out=tfplan
terraform -chdir=./terraform apply -auto-approve tfplan
terraform -chdir=./terraform output
terraform -chdir=./terraform state list
terraform -chdir=./terraform plan -detailed-exitcode            # exit 0
# label update demo (owner default was updated afterwards to keep drift zero)
terraform -chdir=./terraform destroy -auto-approve 2>&1 | tee ./terraform/destroy.log
```

Expected: live 6/6 PASS, then after destroy 5 PASS + 1 SKIP and `TF_EXPECT_DESTROYED=true` in `verify.env`.

## 4. Lab 4 - Kubernetes on Minikube

```bash
minikube status                                        # if stopped: minikube start --driver=docker --cpus=2 --memory=2200
for img in localhost:5000/ssed-frontend:1.0.0 localhost:5000/ssed-frontend:2.0.0 \
           localhost:5000/ssed-backend:1.0.0 postgres:16-alpine redis:7-alpine; do
  minikube image load "$img"
done
kubectl apply -f k8s/
kubectl rollout status deployment/ssed-postgres --timeout=120s
kubectl rollout status deployment/ssed-redis --timeout=120s
kubectl rollout status deployment/ssed-backend --timeout=120s
kubectl rollout status deployment/ssed-frontend --timeout=120s
kubectl get pods -o wide
kubectl get svc ssed-frontend-svc ssed-backend-svc
./verify.sh -c verify.env --suite lab4 --allow-destructive -v > evidence/lab4/verify-lab4.log 2>&1
```

Expected: 7/7 PASS (TC4.6 deletes one frontend Pod and waits for self-healing).

## 5. Lab 5 - Helm

```bash
# v2.0.0 image with visible UI badge
docker build -t localhost:5000/ssed-frontend:2.0.0 --build-arg VITE_APP_VERSION=2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
minikube image load localhost:5000/ssed-frontend:2.0.0
minikube image load localhost:5000/ssed-frontend:1.0.0

helm lint --strict ./helm/ssed-makeup
helm install ssed-release ./helm/ssed-makeup --set image.tag=1.0.0 --wait --timeout 120s
helm history ssed-release
helm upgrade ssed-release ./helm/ssed-makeup --set image.tag=2.0.0 --wait --timeout 120s
helm rollback ssed-release 1 --wait --timeout 120s
helm history ssed-release                 # Revision 3 = Rollback to 1
helm uninstall ssed-release --wait

./verify.sh -c verify.env --suite lab5 --allow-destructive -v > evidence/lab5/verify-lab5.log 2>&1
```

Expected: 6/6 PASS.

## 6. Lab 6 - Prometheus + Grafana

```bash
docker compose -f monitoring/docker-compose.yml up -d
docker ps --format '{{.Names}} {{.Status}} {{.Ports}}' | grep ssed-

# validate
docker exec ssed-prometheus promtool check config /etc/prometheus/prometheus.yml
docker exec ssed-prometheus promtool check rules /etc/prometheus/alerts.yml

# targets and rules
curl -s http://127.0.0.1:9090/api/v1/targets | jq -r '.data.activeTargets[] | "\(.labels.job) \(.health)"'
curl -s http://127.0.0.1:9090/api/v1/rules?type=alert | jq -r '.data.groups[].rules[] | "\(.name) \(.state)"'

# Grafana
curl -s http://127.0.0.1:3000/api/health
curl -s -u admin:admin http://127.0.0.1:3000/api/datasources
curl -s -u admin:admin http://127.0.0.1:3000/api/datasources/uid/prometheus/health
curl -s -u admin:admin "http://127.0.0.1:3000/api/search?type=dash-db"

# incident simulation
docker stop ssed-backend
sleep 30
curl -s http://127.0.0.1:9090/api/v1/alerts | jq -r '.data.alerts[] | "\(.labels.alertname) \(.state)"'
docker compose start backend
curl -s http://127.0.0.1/health

./verify.sh -c verify.env --suite lab6 -v > evidence/lab6/verify-lab6.log 2>&1
```

Expected: 5/5 PASS.

## 7. Final full verification

```bash
./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v > evidence/final-verify.log 2>&1
echo "exit=$?"
```

Expected: 38 test cases; PASS for all except TC3.5, which is SKIP because Terraform resources were destroyed on purpose (`TF_EXPECT_DESTROYED=true`). The live Lab 3 run passed 6/6 (`evidence/lab3/verify-lab3-live.log`). Outputs: `report.json` and `junit.xml` at the repo root, `evidence/final-verify.log`.

## 8. Push to GitHub

```bash
git status --short
git grep -nIE "BEGIN .* PRIVATE KEY|ghp_|github_pat_|AKIA" || true
git push origin main
```

Only push to the fork `https://github.com/Sunny6ara/SSED-ESE-Mock`. Do not push to upstream and do not open a PR.
