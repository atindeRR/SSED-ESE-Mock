# Written Conceptual Answers — AI316B Practical Lab Manual (TaskFlow)

---

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
A user-defined bridge network (such as `app-net` / `ssed-app-net` in `docker-compose.yml`) provides key operational and security advantages over Docker's legacy default `bridge` network:
* **Automatic DNS Service Discovery:** Docker's embedded DNS server resolves container and service names automatically (`backend:3000`, `postgres:5432`, `redis:6379`). On the default `bridge` network, containers can only communicate by IP address unless deprecated `--link` flags are used.
* **Network Isolation:** Only containers explicitly attached to the user-defined bridge network can communicate with each other, isolating `backend`, `postgres`, and `redis` from unrelated containers running on the host.
* **Dynamic Attachment & Configuration:** Containers can be connected to or disconnected from user-defined networks on the fly without recreating them, and custom subnets, gateways, and MTU settings can be configured cleanly.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
In `docker-compose.yml` and `frontend/nginx.conf`, Nginx serves as the single external entry point on port `80`. It serves the compiled React SPA static files from `/usr/share/nginx/html` for `/` and forwards dynamic API and health-check traffic (`/api/` and `/health`) internally over the custom bridge network to `http://backend:3000`. Because `backend`, `postgres`, and `redis` publish zero host ports, Nginx shields internal services from direct external access.

When proxying requests, Nginx opens a new TCP connection to the backend, which would otherwise mask the original client's metadata. The forwarded headers preserve that context:
* `proxy_set_header Host $host;` — Preserves the original `Host` header requested by the client so the backend knows the public domain/host.
* `proxy_set_header X-Real-IP $remote_addr;` — Forwards the actual client IP address instead of the Nginx container's bridge IP.
* `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` — Appends the client IP to the proxy chain for audit logging, rate limiting, and tracing across multiple proxies.
* `proxy_set_header X-Forwarded-Proto $scheme;` — Tells the backend whether the original client connection used `http` or `https`, enabling accurate redirect URLs and cookie security flags.

---

## Lab 2: Container Image Publishing & VM Deployment

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build & Version Tagging:** Build the `frontend` and `backend` images using their Dockerfiles and tag them with explicit semantic versions (avoiding `:latest`), e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`.
2. **Push to Container Registry:** Start or connect to an OCI registry (such as `registry:2` on `localhost:5000` or Docker Hub) and `docker push` both tagged images so they are distributable outside the local build daemon.
3. **Provision & Configure the VM:** Launch the target Linux VM (Multipass or VirtualBox) with Docker Engine installed. If pulling from an HTTP host registry, add `<HOST_IP>:5000` to `insecure-registries` in the VM's `/etc/docker/daemon.json` and restart Docker.
4. **Enforce Firewall & Port Isolation:** Enable `ufw` allowing only `OpenSSH` and `80/tcp`. Do **not** publish internal service ports (`3000`, `5432`, `6379`) in Docker on the VM, because Docker-published `iptables` rules bypass `ufw`.
5. **Pull & Run in Detached Mode:** Pull the versioned images onto the VM (`docker pull`) and launch the full stack (`postgres`, `redis`, `backend`, `frontend`) in detached mode (`docker compose -f vm/docker-compose.vm.yml up -d`) with `DATABASE_URL`, `REDIS_URL`, and `JWT_SECRET` set.
6. **Verify Endpoint:** Confirm container health with `docker ps` and test `http://<VM_IP>/` and `http://<VM_IP>/health` from the host.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
Terraform uses **declarative** HCL configuration (`.tf` files in `./terraform`) where you describe *what* the target infrastructure should look like (networks, volumes, containers, ports, labels) rather than writing imperative step-by-step creation commands. Terraform builds a dependency graph from resource references and reconciles real infrastructure to match the desired declaration.
* **Providers** (e.g., `kreuzwerker/docker`): Executable plugins that implement the resource schemas and translate HCL blocks into API requests against a target platform (Docker Engine, VirtualBox, AWS, etc.).
* **State File (`terraform.tfstate`):** Stores the mapping between HCL resource blocks and real-world resource IDs/metadata. It enables Terraform to detect configuration drift, compute minimal incremental plans, and safely destroy provisioned resources. Because state can contain sensitive attributes, `*.tfstate` and `.terraform/` are excluded via `.gitignore`.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
* `terraform init`: Initializes the working directory, configures the state backend, and downloads the required provider plugins (`kreuzwerker/docker`) and modules.
* `terraform plan`: Refreshes state against live resources, diffs the current state against `.tf` configurations, and outputs a dry-run execution plan (with `-detailed-exitcode`, exit code `0` confirms zero drift / strict idempotency).
* `terraform apply`: Executes the planned create/update/replace operations in dependency order via the provider API and writes the resulting resource metadata to `terraform.tfstate`.
* `terraform destroy`: Resolves resources in reverse dependency order and deletes every resource managed in `terraform.tfstate`, leaving a clean state with `0` tracked resources.

---

## Lab 4: Container Orchestration with Kubernetes

### Explain the exact purpose of the following fields in your manifests:
* `apiVersion`: Specifies the Kubernetes API group and version for the object schema (e.g., `apps/v1` for `Deployment`, `v1` for `Service`, `ConfigMap`, and `Secret`).
* `kind`: Declares the Kubernetes resource type being defined (e.g., `Deployment`, `Service`, `ConfigMap`, `Secret`).
* `metadata`: Holds identifying attributes for the object, including `name`, optional `namespace`, and `labels` used for organization and selection.
* `spec`: Defines the desired state and behavioral configuration of the resource (e.g., replica count and Pod template for a `Deployment`, or ports and selector for a `Service`).
* `replicas`: Sets the desired number of identical Pod instances maintained continuously by the Deployment's ReplicaSet controller (e.g., `replicas: 3` on `ssed-frontend`).
* `selector`: A label query (`matchLabels` in Deployment, flat key-value map in Service) that tells the controller or Service which Pods it owns or routes traffic to.
* `template`: The Pod blueprint embedded inside a `Deployment.spec` (`metadata.labels` + `spec.containers`) used to create and replace Pods during scaling, rollouts, and self-healing.
* Service `type`: Determines how the Service is exposed — `ClusterIP` (`ssed-backend-svc`) exposes an internal cluster-only virtual IP, while `NodePort` (`ssed-frontend-svc` on `30080`) or `LoadBalancer` exposes the Service externally.
* `port`: The port on which the Kubernetes `Service` itself listens for incoming requests (e.g., `80` for `ssed-frontend-svc`, `3000` for `ssed-backend-svc`).
* `targetPort`: The port on the backend Pod container to which the Service forwards traffic (e.g., container port `80` for Nginx, `3000` for Express).

---

## Lab 5: Application Release Management with Helm Charts

### Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
Helm packages Kubernetes manifests into parameterized Go templates (`./helm/ssed-makeup/templates/`) paired with default configuration values (`values.yaml`) and chart metadata (`Chart.yaml`). Helm tracks each deployed instance as a named **release** stored as versioned release Secrets inside the target Kubernetes namespace:
* `helm install`: Renders the chart templates with supplied values, applies the resulting manifests to the cluster, and records the release as **Revision 1** (`status: deployed`).
* `helm upgrade`: Re-renders templates with updated values (e.g., `--set image.tag=2.0.0`), computes a three-way strategic merge patch against the live cluster objects, applies changes, and records **Revision 2** (with `--atomic`, automatically rolls back if Pods fail readiness).
* `helm rollback <release> <revision>`: Restores the Kubernetes manifests and configuration from the specified historical revision (e.g., Revision 1). Importantly, **rollback does not overwrite or delete Revision 1 or Revision 2** — it appends a **new monotonically increasing revision (Revision 3)** whose description records `Rollback to 1`, preserving an immutable audit history.
* `helm uninstall`: Deletes all Kubernetes resources belonging to the release along with its release history Secrets, leaving zero orphaned objects.

---

## Lab 6: Observability, Alerting & Dashboards

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
* **Prometheus** is a **metrics collection, time-series storage, and alerting engine**. It periodically scrapes HTTP `/metrics` endpoints (pull model) from targets (`backend:3000/metrics`, `node-exporter:9100`, `cadvisor:8080`), stores numeric time-series data in its TSDB, evaluates PromQL expressions, and triggers alert rules (`alerts.yml`) when thresholds are breached.
* **Grafana** is a **visualization and analytics platform**. It connects to Prometheus as a data source, executes PromQL queries across configurable time ranges, and renders interactive dashboards (throughput, P95 latency, 5xx error rates, CPU/memory utilization) for operators.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
1. **Metrics (Telemetry Instrumentation):** The TaskFlow backend instruments every request via `metricsMiddleware` (`http_requests_total` counter and `http_request_duration_seconds` histogram), while `node-exporter` and `cAdvisor` expose host and container resource metrics. Prometheus scrapes and stores these continuously.
2. **Alerts (Proactive Detection & Notification):** Alerting rules (`HighBackendLatency`, `BackendServiceDown`, `HighHttp5xxErrorRate`) continuously evaluate PromQL conditions over rolling windows. When P95 latency exceeds `0.5s`, `up == 0`, or `5xx` errors spike, Prometheus transitions the alert from `inactive` to `pending` and then `firing` to notify engineers immediately.
3. **Dashboards (Triage & Root-Cause Diagnosis):** Upon receiving an alert, engineers open Grafana's multi-panel dashboard to correlate spikes in `http_request_duration_seconds` or `5xx` error rates against request throughput and host/container CPU/memory saturation, pinpointing whether an incident is caused by traffic overload, resource exhaustion, or a downstream database/cache outage.
