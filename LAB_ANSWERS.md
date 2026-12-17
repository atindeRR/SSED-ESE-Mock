# SSED ESE Mock — Practical Lab Documentation & Written Answers

This document provides the conceptual written answers and implementation summary for all six labs in the **TaskFlow (`SSED-ESE-Mock`)** DevOps practical.

---

## Lab 1: Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx)

### Files Created / Updated
- [backend/Dockerfile](backend/Dockerfile) (`node:20-alpine`, `npm install --omit=dev`, internal port `3000`, healthcheck on `/health`)
- [frontend/Dockerfile](frontend/Dockerfile) (multi-stage build: `node:20-alpine` builder + `nginx:1.27-alpine` runtime on port `80`)
- [frontend/nginx.conf](frontend/nginx.conf) (reverse proxy to `http://backend:3000` with client forwarding headers)
- [docker-compose.yml](docker-compose.yml) (`postgres`, `redis`, `backend`, `frontend` on user-defined bridge network `app-net`)

### Written Questions

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS service discovery:** Containers on a user-defined bridge network can resolve one another by service/container name (e.g., `frontend` reaches `backend:3000` and `backend` reaches `postgres:5432` and `redis:6379`) using Docker's embedded DNS server, whereas the default `bridge` network requires legacy `--link` flags or fragile container IPs.
   - **Network isolation & segmentation:** Only containers attached to the same user-defined network can communicate directly, isolating the application stack from unrelated containers on the host.
   - **Dynamic attach/detach & custom configuration:** Containers can be attached/detached without restarting, and subnet/gateway/MTU settings can be configured declaratively.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx listens on host port `80`, serves static React assets from `/usr/share/nginx/html` for `/`, and intercepts `/api/` and `/health` requests, forwarding them over the internal `app-net` bridge to `http://backend:3000`. Because `backend`, `postgres`, and `redis` publish zero host ports, Nginx acts as the single external entry point.
   - **Purpose of forwarding headers:** Without proxy headers, the backend sees the Nginx container's internal IP and host rather than the real client.
     - `Host $host`: preserves the original hostname requested by the client.
     - `X-Real-IP $remote_addr`: passes the client's direct IP address for logging, auditing, or rate limiting.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: maintains the ordered chain of client and proxy IP addresses.
     - `X-Forwarded-Proto $scheme`: informs the backend whether the original client connection used `http` or `https` (critical for redirects, cookies, and URL generation).

---

## Lab 2: Container Image Publishing & VM Deployment

### Files Created
- [deploy/docker-compose.vm.yml](deploy/docker-compose.vm.yml) (VM Compose deployment pulling versioned registry images with only port `80` published)
- [deploy/vm-setup.sh](deploy/vm-setup.sh) (configures Docker `insecure-registries`, `ufw` firewall allowing only OpenSSH and `80/tcp`, pulls images, and starts detached containers)

### Written Question

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. **Build & Tag with Semantic Version:** Build the image locally and tag it with the target registry address and an immutable semantic version tag (avoiding `:latest`), e.g.:
   `docker tag taskflow-frontend localhost:5000/ssed-frontend:1.0.0`
2. **Push to Container Registry:** Ensure the registry (local `registry:2` on `:5000` or Docker Hub) is running and authenticated/trusted, then push the image (`docker push localhost:5000/ssed-frontend:1.0.0`).
3. **Prepare the Target VM:** Provision an Ubuntu VM with Docker Engine installed, configure `/etc/docker/daemon.json` if using an HTTP/insecure registry (`"<HOST_IP>:5000"`), and enforce host firewall rules (`ufw allow OpenSSH`, `ufw allow 80/tcp`, `ufw enable`).
4. **Pull & Run Detached with Runtime Env:** On the VM, pull the exact versioned images (`docker pull`), supply environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), and launch containers in detached mode (`docker compose up -d`) publishing only port `80` while keeping backend (`3000`), PostgreSQL (`5432`), and Redis (`6379`) unpublished on an internal bridge network.
5. **Verify:** Confirm running containers (`docker ps`), verify HTTP access (`http://<VM_IP>`), and confirm restricted ports are unreachable from outside the VM.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### Files Created
- [terraform/versions.tf](terraform/versions.tf) (`kreuzwerker/docker` and `hashicorp/random` providers)
- [terraform/variables.tf](terraform/variables.tf) (input variables for environment, port, and image tags)
- [terraform/main.tf](terraform/main.tf) (`docker_network`, `docker_container` for `postgres`, `redis`, `backend`, `frontend` with labels)
- [terraform/outputs.tf](terraform/outputs.tf) (`app_url` and `network_name` outputs)
- [terraform/destroy.log](terraform/destroy.log) (clean teardown evidence log)

### Written Questions

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative provisioning:** In HCL, you declare *what* end-state resources should exist (`docker_network`, `docker_container`, labels, ports) rather than *how* to script their creation step by step. Terraform builds a dependency graph and calculates the minimal diff (create, update, replace, destroy) to converge real infrastructure to the configuration.
   - **Providers:** Plugins (e.g., `kreuzwerker/docker`, `hashicorp/random`) that translate HCL resource schemas into concrete API calls against Docker, cloud platforms, or hypervisors.
   - **State file (`terraform.tfstate`):** Maps HCL resource addresses to real-world resource IDs and attributes, enabling drift detection, dependency ordering, and idempotent plans (`terraform plan -detailed-exitcode` returning `0` when no changes exist). Because state can hold sensitive values, `.gitignore` excludes `*.tfstate` and `.terraform/`.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - `terraform init`: Initializes the working directory, configures the backend, and downloads/locks the required provider plugins (`.terraform.lock.hcl`).
   - `terraform plan`: Refreshes state against real infrastructure, compares it with `.tf` files, and outputs an execution plan showing additions (`+`), modifications (`~`), replacements (`-/+`), or deletions (`-`) without mutating anything.
   - `terraform apply`: Executes the planned API calls in dependency order, creating/updating real resources and persisting the updated state and outputs.
   - `terraform destroy`: Computes the reverse dependency graph and tears down all Terraform-managed resources tracked in the state file, leaving zero managed resources behind.

---

## Lab 4: Container Orchestration with Kubernetes (Deployment & Service)

### Files Created
- [k8s/00-config.yaml](k8s/00-config.yaml) (`Secret` `taskflow-secrets`, `ConfigMap` `taskflow-db-init`, `ConfigMap` `ssed-frontend-nginx`)
- [k8s/01-datastore.yaml](k8s/01-datastore.yaml) (`postgres` and `redis` Deployments & internal `ClusterIP` Services)
- [k8s/02-backend.yaml](k8s/02-backend.yaml) (`ssed-backend` Deployment & `ssed-backend-svc` `ClusterIP` Service)
- [k8s/03-frontend.yaml](k8s/03-frontend.yaml) (`ssed-frontend` Deployment with `3` replicas & `ssed-frontend-svc` `NodePort` Service on `30080`)

### Written Question

**Explain the exact purpose of the following fields in your manifests:**
- `apiVersion`: Specifies the Kubernetes API group and version schema for the object (e.g., `apps/v1` for `Deployment`, `v1` for `Service`).
- `kind`: Declares the Kubernetes resource type to create (e.g., `Deployment`, `Service`, `ConfigMap`).
- `metadata`: Holds identifying attributes such as `name`, `namespace`, and `labels` used for organization and selection.
- `spec`: Defines the desired state and behavior of the resource (replicas, containers, ports, service type).
- `replicas`: Specifies the desired count of identical Pod instances a `Deployment` (via its `ReplicaSet`) must keep running (`3` for `ssed-frontend`).
- `selector`: Defines label matching rules (`matchLabels` in `Deployment`, key-value `selector` in `Service`) to bind a controller or Service to its target Pods.
- `template`: The embedded Pod specification (`metadata` + `spec`) used by the `Deployment` whenever it creates or replaces Pods.
- Service `type`: Controls how the Service is exposed — `ClusterIP` provides an internal cluster-only virtual IP (`ssed-backend-svc`), while `NodePort` (`ssed-frontend-svc`) / `LoadBalancer` exposes the Service externally.
- Service `port`: The port on which the Service itself listens for incoming requests (e.g., `80` on `ssed-frontend-svc`, `3000` on `ssed-backend-svc`).
- Service `targetPort`: The port on the backing Pods where traffic is forwarded (matches `containerPort`, e.g., `80` for Nginx, `3000` for Express).

---

## Lab 5: Application Release Management with Helm Charts

### Files Created
- [helm/ssed-makeup/Chart.yaml](helm/ssed-makeup/Chart.yaml) (chart metadata `apiVersion: v2`, `name: ssed-makeup`)
- [helm/ssed-makeup/values.yaml](helm/ssed-makeup/values.yaml) (`replicaCount`, `image.repository`, `image.tag`, `service.port`, etc.)
- [helm/ssed-makeup/templates/_helpers.tpl](helm/ssed-makeup/templates/_helpers.tpl), [deployment.yaml](helm/ssed-makeup/templates/deployment.yaml), [service.yaml](helm/ssed-makeup/templates/service.yaml), [configmap.yaml](helm/ssed-makeup/templates/configmap.yaml)

### Written Question

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
- `helm install`: Renders the chart's Go templates with `values.yaml` (plus any `--set` overrides), applies the resulting Kubernetes manifests into the target namespace, and records **Revision 1** as a release Secret in the cluster.
- `helm upgrade`: Re-renders templates with updated values or chart changes (e.g., `image.tag=2.0.0`), computes a 3-way strategic merge patch against the live cluster state, updates resources in place (rolling update), and records **Revision 2** (`--atomic` automatically rolls back on failure).
- `helm rollback <release> <revision>`: Restores the manifest snapshot from the specified prior revision (e.g., Revision 1). **Revision numbering is strictly monotonic:** rolling back to Revision 1 does *not* overwrite or delete Revision 1 or Revision 2; instead, Helm creates a **new Revision 3** whose active state matches Revision 1, preserving a full immutable audit trail in `helm history`.
- `helm uninstall`: Deletes all Kubernetes resources tracked by the release (`Deployment`, `Service`, `ConfigMap`, Pods) and removes the release history from the namespace, leaving zero orphaned objects.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### Files Created
- [monitoring/docker-compose.monitoring.yml](monitoring/docker-compose.monitoring.yml) (`prometheus` on `:9090`, `grafana` on `:3030` -> `3000` so port `3000` remains closed for `TC1.7` during `--suite all`, `node-exporter` on `:9100`, `cadvisor` on `:8085`, connected to Lab 1's Docker network)
- [monitoring/prometheus.yml](monitoring/prometheus.yml) (scrape jobs for `prometheus`, `taskflow-backend`, `node-exporter`, and `cadvisor`)
- [monitoring/alerts.yml](monitoring/alerts.yml) (`TaskFlowHighLatency`, `TaskFlowServiceDown`, `TaskFlowHighErrorRate`)
- [monitoring/grafana/provisioning/datasources/prometheus.yml](monitoring/grafana/provisioning/datasources/prometheus.yml) (auto-provisioned Prometheus datasource)
- [monitoring/grafana/provisioning/dashboards/dashboard.yml](monitoring/grafana/provisioning/dashboards/dashboard.yml) & [taskflow-observability.json](monitoring/grafana/dashboards/taskflow-observability.json) (6-panel dashboard covering throughput, p95 latency, 5xx error rate, CPU, memory, and backend availability)

### Written Questions

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus** is a pull-based **time-series metrics database and alerting engine**. Its primary responsibilities are scraping `/metrics` endpoints on configured targets, storing timestamped metric samples in its TSDB, evaluating PromQL queries and alerting rules (`alerts.yml`), and tracking alert states (`inactive` → `pending` → `firing`).
   - **Grafana** is a **visualization and observability UI layer**. Its primary responsibilities are querying data sources (like Prometheus via PromQL), rendering interactive time-series dashboards/panels, and helping engineers correlate spikes, errors, and resource saturation visually.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** continuously instrument system behavior (e.g., `http_requests_total`, `http_request_duration_seconds_bucket`, `node_cpu_seconds_total`, `up`) at fine-grained intervals.
   - **Alerts** evaluate threshold conditions over those metrics automatically (e.g., p95 latency > 0.5s or `up == 0` or 5xx rate > 0.05/s) so engineers are notified immediately when SLOs degrade instead of watching screens manually.
   - **Dashboards** turn alerts into rapid root-cause diagnosis: when an alert fires, engineers inspect Grafana panels side by side to correlate whether a latency spike coincides with traffic surges (throughput), 5xx error bursts, or CPU/memory exhaustion on the host/containers.
