# TaskFlow DevOps Lab Submission Guide

This guide completes the repository's static deliverables and includes runtime verification results from this machine. The repository asks for six labs, written answers, and runtime screenshots. Automated checks completed; capture the requested screenshots on your own machine using the evidence commands below. No screenshots are included in this package.

## Start locally

Use WSL2 Ubuntu or Git Bash on Windows. From the project root:

```bash
cp .env.example .env
# Edit .env and replace POSTGRES_PASSWORD, its matching password in DATABASE_URL,
# and JWT_SECRET with private random values.
docker compose up --build -d
docker compose ps
curl -i http://127.0.0.1/health
curl -i http://127.0.0.1/api/
```

The API root may return 404 because the app defines `/api/auth/...` and `/api/tasks`, not a bare `/api/` route; use the frontend login/register screen to verify API functionality. Health should return JSON with PostgreSQL and Redis marked `ok`. The backend, database, and cache are not published to host ports.

## Lab 1 — Docker Compose and Nginx

Implemented in `docker-compose.yml`, `backend/Dockerfile`, `frontend/Dockerfile`, and `frontend/nginx.conf`. The frontend Nginx container is the only app service published on host port 80. `app-net` is a user-defined bridge and all internal dependencies use Compose DNS names. PostgreSQL and Redis health checks gate backend startup; the backend health endpoint checks both dependencies. Nginx forwards the original host and client headers.

Capture evidence after startup with `docker compose ps`, `docker network inspect ssed-app-net`, `docker port <backend-container>`, `curl -i http://127.0.0.1/health`, and the TaskFlow page in a browser. In Nginx, validate syntax with `docker compose exec frontend nginx -t`.

**Written answers**

1. A user-defined bridge gives the application its own isolated network and built-in DNS resolution by service name. It is easier to scope and inspect than the shared default bridge, and services can communicate without hard-coded container IP addresses.
2. Nginx receives browser requests, serves the compiled React files, and forwards `/api/` and `/health` to the backend over the private network. `Host`, `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto` preserve the original request host, client address, proxy chain, and scheme so upstream code and logs see the client context.

## Lab 2 — Registry and local VM

The application images are version-tagged and the frontend build can embed a visible version label. Start the registry on the host and publish v1:

```bash
docker run -d --restart unless-stopped -p 5000:5000 --name local-registry registry:2
docker compose build
docker tag ssed-frontend:1.0.0 localhost:5000/ssed-frontend:1.0.0
docker tag ssed-backend:1.0.0 localhost:5000/ssed-backend:1.0.0
docker push localhost:5000/ssed-frontend:1.0.0
docker push localhost:5000/ssed-backend:1.0.0
```

Create an Ubuntu VM with Multipass or VirtualBox, install Docker in it, and configure its Docker daemon to trust the host registry address (`<HOST_LAN_IP>:5000`). The host registry must listen on a LAN-reachable interface and the VM must be able to reach that address. Set `VM_PUBLIC_IP` and the absolute `VM_SSH_KEY` in `verify.env`. For a loadable remote image, replace `localhost` with the host IP when pulling inside the VM. Start the VM application with the same image tags and only publish Nginx on port 80. Do not publish backend, PostgreSQL, or Redis ports. Allow SSH and TCP/80 through UFW, then verify `http://<VM_IP>` from the host.

Copy `deploy/vm/docker-compose.yml` and `deploy/vm/init.sql` to a directory on the VM. Copy `.env.example` there as `.env`, set `REGISTRY_HOST=<HOST_LAN_IP>`, and replace both occurrences of the database password plus the JWT secret with private values. Then run `docker compose up -d` from that directory. On the VM, configure `/etc/docker/daemon.json` with its reachable host-registry address under `insecure-registries`, restart Docker, and confirm both `ssed-frontend:1.0.0` and `ssed-backend:1.0.0` appear in `docker ps`/`docker image ls`.

**Written answer**

Build the image from the source and tag it with a version; authenticate or configure the target registry; push the image; make the registry reachable and trusted by the VM; pull the exact version on the VM; provide runtime configuration and secrets; start the containers on a private network with only the web proxy published; and confirm the VM endpoint and service health. This sequence separates image creation from deployment while keeping the deployed artifact identifiable and repeatable.

## Lab 3 — Terraform

`terraform/` declares a labelled Docker network, a pinned Nginx image, and a labelled container with a local endpoint. Run from the repository root:

```bash
terraform -chdir=terraform fmt -recursive
terraform -chdir=terraform init
export TF_VAR_postgres_password='use-a-private-local-password'
export TF_VAR_jwt_secret='use-a-private-random-signing-secret'
terraform -chdir=terraform plan
terraform -chdir=terraform apply
terraform -chdir=terraform output
terraform -chdir=terraform state list
terraform -chdir=terraform plan -detailed-exitcode
```

The final plan should exit with code `0` when nothing changed. For the required minor-change exercise, change a resource label, review the plan, apply it, and capture the plan/output/state list. To meet the clean teardown evidence requirement:

```bash
terraform -chdir=terraform destroy 2>&1 | tee terraform/destroy.log
```

After destroy, set `TF_EXPECT_DESTROYED=true` in `verify.env`. Terraform state and plugin files are ignored by Git.

**Written answers**

1. Terraform describes the desired infrastructure as configuration and compares it with the recorded and observed state to decide what actions are needed. A provider translates Terraform resources into operations against a platform such as Docker. The state file maps declared resources to real objects and stores their attributes so Terraform can plan updates and detect drift; it must be protected and not committed.
2. `init` prepares the working directory and installs providers; `plan` previews proposed changes; `apply` performs the reviewed changes and records the resulting state; `destroy` removes the managed resources and updates state to reflect their removal.

## Lab 4 — Kubernetes

`k8s/taskflow.yaml` includes the frontend deployment at three replicas, backend, PostgreSQL, Redis, services, a database initialization ConfigMap, and placeholder application Secrets. Replace the placeholder secret values before using the cluster. Build/push both images as in Lab 2, then make them available to Minikube or Kind:

```bash
minikube image load localhost:5000/ssed-frontend:1.0.0
minikube image load localhost:5000/ssed-backend:1.0.0
kubectl apply -f k8s/
kubectl rollout status deployment/ssed-frontend
kubectl get pods,services,endpoints
kubectl delete pod "$(kubectl get pods -l app=ssed-frontend -o jsonpath='{.items[0].metadata.name}')"
kubectl get pods -l app=ssed-frontend -w
kubectl port-forward service/ssed-frontend-svc 8081:80
```

For Kind, use `kind load docker-image ...` instead. Browse to `http://127.0.0.1:8081`. Update the Secret `DATABASE_URL` if you change the PostgreSQL password. The database in this teaching manifest has no persistent volume; data resets when its pod is recreated.

**Written answer**

`apiVersion` selects the Kubernetes API schema; `kind` identifies the resource type; `metadata` gives it a name, namespace, and labels; `spec` describes the desired state. In a Deployment, `replicas` is the desired pod count, `selector` identifies the pods it manages, and `template` describes the pods to create. A Service `type` determines how it is exposed (`ClusterIP` is internal, `NodePort` opens a port on cluster nodes); `port` is the port clients use on the Service, and `targetPort` is the port on the selected pod.

## Lab 5 — Helm

`helm/ssed-makeup` is a self-contained chart for the frontend, API, PostgreSQL, and Redis. It is parameterized for image repository/tag, replica count, and service port. Install it into a dedicated namespace so its `backend` Service does not conflict with Lab 4. The frontend reports its build version in the UI, so build v1 and v2 separately before the release exercise:

```bash
docker build -t localhost:5000/ssed-frontend:1.0.0 --build-arg VITE_APP_VERSION=1.0.0 frontend
docker push localhost:5000/ssed-frontend:1.0.0
docker build -t localhost:5000/ssed-frontend:2.0.0 --build-arg VITE_APP_VERSION=2.0.0 frontend
docker push localhost:5000/ssed-frontend:2.0.0
minikube image load localhost:5000/ssed-frontend:1.0.0
minikube image load localhost:5000/ssed-frontend:2.0.0
helm lint --strict helm/ssed-makeup
kubectl create namespace taskflow-helm
helm install ssed-release helm/ssed-makeup -n taskflow-helm --set image.tag=1.0.0 --wait --timeout 120s
helm history ssed-release -n taskflow-helm
helm upgrade ssed-release helm/ssed-makeup -n taskflow-helm --set image.tag=2.0.0 --wait --timeout 120s
helm history ssed-release -n taskflow-helm
helm rollback ssed-release 1 -n taskflow-helm --wait --timeout 120s
helm history ssed-release -n taskflow-helm
helm uninstall ssed-release -n taskflow-helm
```

The verifier's `--allow-destructive` mode performs its lifecycle in a temporary namespace; both tags need to be available to the cluster first.

**Written answer**

`install` creates a release from a chart and records its configuration and rendered resources. `upgrade` applies a new chart/configuration and records a new revision. `rollback` re-applies the configuration of a chosen earlier revision as a new release revision, preserving the history; it does not erase or renumber later entries. Thus installing is revision 1, upgrading is revision 2, and rolling back to revision 1 creates revision 3. `uninstall` removes the resources managed by the release and deletes the active release record (history retention depends on Helm options/version).

## Lab 6 — Prometheus and Grafana

`monitoring/prometheus.yml` scrapes the backend, Prometheus, Node Exporter, and cAdvisor. `monitoring/alerts.yml` contains latency, target-down, and HTTP error-rate rules. Grafana provisioning installs a Prometheus data source and a five-panel dashboard. Start monitoring alongside the application:

```bash
docker compose --profile monitoring up --build -d
curl http://127.0.0.1:9090/api/v1/targets
curl -u admin:admin http://127.0.0.1:3000/api/health
```

Open Prometheus at `http://127.0.0.1:9090` and Grafana at `http://127.0.0.1:3002` (`admin` / `admin` unless changed in `.env`). Host port 3000 is already occupied by another local service, so Compose maps Grafana’s container port 3000 to host port 3002. Generate real requests through the UI or a load tool; to simulate downtime, stop the backend briefly and inspect Prometheus Alerts. Capture the targets page, dashboard with live data, alert state, and terminal command used for the incident. Do not claim an alert fired until you observe it.

**Written answers**

1. Prometheus collects and stores time-series metrics, evaluates PromQL queries and alert rules, and exposes the resulting data. Grafana queries data sources such as Prometheus and presents the metrics as dashboards; it is primarily the visualization and exploration layer.
2. Instrumentation produces metrics, Prometheus scrapes and stores them, and alert rules evaluate those time series against thresholds or failure conditions. An alert notification identifies a symptom that needs attention; dashboards provide surrounding request, latency, error, CPU, and memory trends that help an operator find when the problem began and which service or resource is involved. Metrics preserve the evidence needed to compare intermittent incidents over time.

## Final verification and screenshots

Run per-lab checks after the required local services are running:

```bash
chmod +x verify.sh
./verify.sh -c verify.env --suite lab1 -v
./verify.sh -c verify.env --suite lab3 -v
./verify.sh -c verify.env --suite lab4 -v
./verify.sh -c verify.env --suite lab5 -v
./verify.sh -c verify.env --suite lab6 -v
```

Lab 2 additionally needs your VM IP and SSH key. The complete suite includes destructive Kubernetes pod deletion and Helm lifecycle actions; use the repository's `--allow-destructive` option only when you are ready for those actions. Save actual terminal and browser screenshots in your course submission folder. Keep credentials private and do not commit `.env`, SSH keys, Terraform state, or screenshots containing secrets.
