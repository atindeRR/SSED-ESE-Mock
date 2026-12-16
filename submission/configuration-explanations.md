# Configuration Explanations (Labs 1–6)

## Lab 1: Docker Compose & Nginx Reverse Proxy
- **`backend/Dockerfile`**: Uses pinned `node:22-alpine`, installs production dependencies with `npm install --omit=dev` (since no lockfile exists), copies `src/`, and exposes port `3000`.
- **`frontend/Dockerfile`**: Multi-stage build using `node:22-alpine` (`npm install` + `npm run build`) to produce static Vite assets, copied into `nginx:1.27-alpine` with `frontend/nginx.conf`.
- **`frontend/nginx.conf`**: Serves the React SPA on port `80`, proxies `/api/` and `/health` to `http://backend:3000` over Docker DNS, and forwards `Host`, `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto`.
- **`docker-compose.yml`**: Defines an explicit bridge network `app-net` (`driver: bridge`), mounts `./backend/db/init.sql` into `postgres:16-alpine`, runs `redis:7-alpine`, enforces health-check-gated `depends_on` ordering, applies `restart: unless-stopped`, and publishes only port `80:80` on `frontend` while keeping `backend`, `postgres`, and `redis` internal.

## Lab 2: Local Registry & Multipass Ubuntu VM
- **Registry (`local-registry`)**: Runs `registry:2` on host port `5001` (avoiding macOS AirPlay Receiver on port `5000`), storing `localhost:5001/ssed-frontend:1.0.0` and `localhost:5001/ssed-backend:1.0.0`.
- **VM (`taskflow-vm`)**: Ubuntu 24.04 LTS launched via Multipass (`192.168.252.2`). Docker is configured with `{"insecure-registries": ["192.168.252.1:5001"]}` to pull images from the host gateway, UFW allows only `22/tcp` (`OpenSSH`) and `80/tcp`, and only `frontend` publishes host port `80:80` on the VM.

## Lab 3: Terraform IaC (`./terraform`)
- **`providers.tf`**: Pins `kreuzwerker/docker` (`~> 3.0`) and `hashicorp/random` (`~> 3.6`).
- **`variables.tf`**: Parameterizes `environment`, `frontend_port` (`8082`), `postgres_db`, `postgres_user`, and versioned app images.
- **`main.tf`**: Generates DB/JWT credentials dynamically via `random_password` (zero hardcoded secrets), provisions `docker_network.taskflow_net`, `docker_volume.pg_data`, and containers for `postgres` (injecting `init.sql` via `upload` to avoid macOS `/host_mnt` bind-mount plan drift), `redis`, `backend`, and `frontend`, with resource labels and dependency ordering.
- **`outputs.tf`**: Exposes `app_url` and `network_name`.

## Lab 4: Kubernetes Manifests (`./k8s`)
- **`configmap.yaml`**: Stores `init.sql` (`taskflow-init-sql`) and Nginx reverse-proxy configuration (`taskflow-nginx-conf`) using `kube-dns` and FQDN `ssed-backend-svc.default.svc.cluster.local:3000`.
- **`postgres.yaml` & `redis.yaml`**: Single-replica Deployments and internal `ClusterIP` Services (`postgres`, `redis`) reading credentials from `taskflow-secrets`.
- **`backend.yaml`**: `ssed-backend` Deployment (`localhost:5001/ssed-backend:1.0.0`, `imagePullPolicy: IfNotPresent`, `/health` readiness/liveness probes) exposed internally via `ClusterIP` Service `ssed-backend-svc` on port `3000`.
- **`frontend.yaml`**: `ssed-frontend` Deployment with `replicas: 3`, matching `app: taskflow, tier: frontend` labels/selectors, exposed externally via `NodePort` Service `ssed-frontend-svc` (`80:30080`).

## Lab 5: Helm Chart (`./helm/ssed-makeup`)
- **`Chart.yaml` & `values.yaml`**: Helm v2 application chart parameterizing `replicaCount`, `image.repository`, `image.tag`, `image.pullPolicy`, `service.type`, `service.port`, and `service.targetPort`.
- **`templates/`**: Namespace-agnostic `Deployment`, `Service` (dynamic `NodePort` allocation to avoid multi-namespace `nodePort` conflicts), `ConfigMap` (routing to `ssed-backend-svc.{{ .Release.Namespace }}.svc.cluster.local`), and `_helpers.tpl`.

## Lab 6: Monitoring & Observability (`./monitoring`)
- **`docker-compose.yml`**: Deploys `prom/prometheus:v2.55.1` (port `9090`), `prom/node-exporter:v1.8.2` (port `9100`), `gcr.io/cadvisor/cadvisor:v0.49.1` (port `8085`), and `grafana/grafana:11.3.0` (port `3000`). Prometheus joins `ssed-ese-mock_app-net` to scrape `backend:3000/metrics`.
- **`prometheus.yml`**: Scrapes `prometheus`, `taskflow-backend` (`/metrics`), `node-exporter`, and `cadvisor` every `5s` and loads `/etc/prometheus/alerts.yml`.
- **`alerts.yml`**: Defines 3 alerting rules (`TaskFlowBackendDown`, `TaskFlowHighResponseLatency`, `TaskFlowHigh5xxErrorRate`) validated with `promtool check rules`.
- **`grafana/`**: Provisions the Prometheus datasource (`uid: prometheus`) and the 5-panel `TaskFlow Observability Dashboard` (Request Throughput, Response Latency p95/avg, HTTP Error Rate 4xx/5xx, CPU Utilization, Memory Utilization).
