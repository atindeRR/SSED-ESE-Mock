# End-to-End Localhost Execution Runbook (Labs 1–6)

Run these commands from **Git Bash** in `C:\Users\praga\.gemini\antigravity\scratch\SSED-ESE-Mock` (all static files, Dockerfiles, Compose files, Terraform HCL, K8s manifests, Helm chart, Prometheus/Grafana configs, and `verify.env` are already prepared).

---

## 0. Start Docker Desktop & Local Registry

1. Launch **Docker Desktop** from the Windows Start menu (verify **Settings → Docker Engine** includes `"insecure-registries": ["localhost:5000", "host.docker.internal:5000"]` — already added to `C:\Users\praga\.docker\daemon.json`).
2. Confirm Docker is ready and start the local OCI registry:
   ```bash
   docker info
   docker run -d -p 5000:5000 --restart unless-stopped --name local-registry registry:2
   ```

---

## 1. Lab 1 — Docker Compose & Nginx Reverse Proxy

```bash
docker compose up -d --build
docker compose ps
docker exec "$(docker compose ps -q frontend)" nginx -t
bash verify.sh -c verify.env --suite lab1 -v
```

---

## 2. Lab 2 — Local Registry Push & Vagrant VM (`./vm/Vagrantfile`)

1. Power off `devops-lab` if it is running (to free host RAM):
   ```bash
   VBoxManage controlvm devops-lab poweroff 2>/dev/null || true
   ```
2. Push `1.0.0` images to the local registry (must be running on `localhost:5000` before `vagrant up`):
   ```bash
   docker push localhost:5000/ssed-frontend:1.0.0
   docker push localhost:5000/ssed-backend:1.0.0
   ```
3. Boot and auto-provision the Vagrant Ubuntu 22.04 VM (`192.168.56.101`, SSH key, Docker, `192.168.56.1:5000`, `ufw`, and all 4 containers):
   ```bash
   cd vm
   vagrant up
   cd ..
   ```
   *(If you run `vagrant up` before pushing the images to `localhost:5000`, push the images and then run `cd vm && vagrant provision --provision-with deploy && cd ..`.)*
4. Verify Lab 2:
   ```bash
   ./verify.sh -c verify.env --suite lab2 -v
   ```

---

## 3. Lab 3 — Terraform IaC Lifecycle

```bash
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform output
terraform -chdir=./terraform state list
terraform -chdir=./terraform plan -detailed-exitcode
# Modify a variable/label (e.g. -var="release_stage=lab3-v2") and apply:
terraform -chdir=./terraform apply -auto-approve -var="release_stage=lab3-v2"
bash verify.sh -c verify.env --suite lab3 -v
# Optional teardown (if grading teardown mode):
# terraform -chdir=./terraform destroy -auto-approve 2>&1 | tee ./terraform/destroy.log
# Then set TF_EXPECT_DESTROYED=true in verify.env and re-run --suite lab3
```

---

## 4. Labs 4 & 5 — Minikube, Kubernetes & Helm Chart

1. Start Minikube and load both `1.0.0` and `2.0.0` images:
   ```bash
   minikube start --driver=docker
   # Build v2.0.0 frontend with a visible UI label change (e.g., TaskFlow v2.0.0), or tag & push:
   # (Revert frontend/src/main.jsx after building 2.0.0 if you only want 2.0.0 in the registry)
   docker build -t localhost:5000/ssed-frontend:2.0.0 ./frontend
   docker push localhost:5000/ssed-frontend:2.0.0

   minikube image load localhost:5000/ssed-frontend:1.0.0
   minikube image load localhost:5000/ssed-frontend:2.0.0
   minikube image load localhost:5000/ssed-backend:1.0.0
   ```
2. Apply Lab 4 manifests & verify:
   ```bash
   kubectl apply -f ./k8s
   kubectl rollout status deployment/ssed-frontend --timeout=60s
   kubectl get pods,svc
   bash verify.sh -c verify.env --suite lab4 --allow-destructive -v
   ```
3. Run Lab 5 Helm lifecycle & verify:
   ```bash
   helm lint --strict ./helm/ssed-makeup
   helm install ssed-release ./helm/ssed-makeup --set image.tag=1.0.0 --wait
   helm upgrade ssed-release ./helm/ssed-makeup --set image.tag=2.0.0 --atomic --wait
   helm history ssed-release
   helm rollback ssed-release 1 --wait
   helm history ssed-release
   helm uninstall ssed-release
   bash verify.sh -c verify.env --suite lab5 --allow-destructive -v
   ```

---

## 5. Lab 6 — Prometheus, Alerting & Grafana

```bash
docker compose -f monitoring/docker-compose.monitoring.yml up -d --wait
bash verify.sh -c verify.env --suite lab6 -v
```
* Grafana URL (mapped to `3030:3000` to avoid colliding with Lab 1's `TC1.7` host-port `3000` check during `--suite all`): `http://127.0.0.1:3030` (`admin` / `admin`)
* Prometheus URL: `http://127.0.0.1:9090`

---

## 6. Full End-to-End Verification & Push to GitHub

```bash
bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
```

To push your committed lab work to your GitHub (`https://github.com/Pragatigupta2508`):
1. Create a new repository on GitHub (e.g., `SSED-ESE-Mock`) or fork `https://github.com/atindeRR/SSED-ESE-Mock`.
2. Commit and push:
   ```bash
   git remote set-url origin https://github.com/Pragatigupta2508/SSED-ESE-Mock.git
   git add .
   git commit -m "Complete Labs 1-6: Docker, VM, Terraform, K8s, Helm, Prometheus/Grafana"
   git push -u origin main
   ```
