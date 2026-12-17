# Written Conceptual Answers — End-to-End DevOps Lab Manual (TaskFlow)

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
1. **Automatic DNS Service Discovery:** Containers attached to a user-defined bridge network (`app-net`) automatically resolve each other by container or Compose service name (e.g., `frontend` resolving `backend:3000`, and `backend` resolving `postgres:5432` and `redis:6379`) via Docker's embedded DNS server (`127.0.0.11`). The default `bridge` network does not provide automatic name-based DNS resolution (only IP addresses or legacy `--link`).
2. **Network Isolation & Segmentation:** A user-defined bridge isolates the application stack from unrelated containers running on the default `bridge` network, reducing unintended cross-container traffic.
3. **Dynamic Attachment & Configurability:** Containers can be attached or detached on the fly without restarting, and subnet/gateway/MTU settings can be customized per network.
4. **Scoped Port Exposure:** Internal services (`backend`, `postgres`, `redis`) can communicate on their container ports inside the bridge network without publishing `ports:` to the host interface.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
- **Role as Reverse Proxy:** Nginx listens on the public entry point (`port 80`), serves the compiled React SPA static files (`index.html`, JS/CSS) directly from `/usr/share/nginx/html`, and intercepts `/api/` and `/health` requests, forwarding (`proxy_pass`) them over the internal Docker bridge network to `http://backend:3000`. Clients never communicate directly with the Express backend container, PostgreSQL, or Redis.
- **Purpose of Forwarded Client Headers:** Because Nginx terminates the client's TCP/HTTP connection and opens a new upstream connection to `backend:3000`, the backend would otherwise see Nginx's internal IP and `Host` header. Forwarding headers preserves original request context:
  - `proxy_set_header Host $host;` — Preserves the original `Host` header requested by the client (needed for virtual hosting, link generation, and CORS/origin checks).
  - `proxy_set_header X-Real-IP $remote_addr;` — Passes the client's true IP address for access logs, rate limiting, and audit trails.
  - `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` — Appends the client IP to the chain of proxy hops traversed by the request.
  - `proxy_set_header X-Forwarded-Proto $scheme;` — Informs the backend whether the client connected via `http` or `https` (critical for secure cookies, redirects, and URL generation).

---

## Lab 2: Container Image Publishing & VM Deployment

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build and Tag Locally:** Build the application images from their `Dockerfile`s and tag them with explicit semantic version tags pointing to the target registry (e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`, avoiding `:latest`).
2. **Push to a Container Registry:** Start/authenticate with the container registry (`registry:2` on port `5000` or a cloud registry) and push both tagged images (`docker push <registry>/<repo>:<version>`).
3. **Prepare the VM Environment & Firewall:** Provision the Linux VM (VirtualBox/Multipass), install Docker Engine, configure `insecure-registries` in `/etc/docker/daemon.json` if using a plain-HTTP local registry (`<HOST_IP>:5000`), and configure `ufw` to allow only SSH (`OpenSSH`) and HTTP (`80/tcp`) while leaving backend/database ports (`3000`, `5432`, `6379`) unpublished on the host network.
4. **Pull and Run on the VM:** SSH into the VM, create a user-defined Docker bridge network, pull the versioned images from the registry, start PostgreSQL (with `init.sql`) and Redis internally, and run the backend and frontend containers in detached mode (`docker run -d`) with the required environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), publishing only port `80` on the frontend Nginx container.
5. **Verify:** Confirm `docker ps` shows running containers, verify the application responds on `http://<VM_IP>`, and confirm restricted internal ports are unreachable from outside the VM.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
- **Declarative Provisioning:** In HCL (`.tf` files), you declare the *desired end state* of infrastructure (networks, containers, ports, labels) rather than writing imperative step-by-step scripts. Terraform constructs a dependency graph and computes the minimal diff required to transition real infrastructure to match that desired state, guaranteeing idempotency on repeated runs.
- **Role of Providers:** Providers (such as `kreuzwerker/docker`, `terra-farm/virtualbox`, or cloud providers) are plugins that translate Terraform's HCL resource schemas into concrete API calls against the target platform (e.g., Docker Engine API) for CRUD operations.
- **Role of the State File (`terraform.tfstate`):** The state file maps HCL resource definitions to real-world resource IDs and attributes, caches metadata for dependency ordering and drift detection during `plan`, and enables safe updates and clean `destroy` operations. Because state can contain sensitive attributes, it is excluded from Git via `.gitignore`.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
1. **`terraform init`:** Initializes the working directory, downloads and installs the required provider plugins specified in `required_providers`, configures the backend for state storage, and creates/verifies `.terraform.lock.hcl`.
2. **`terraform plan`:** Refreshes state against real infrastructure, compares the current state with the `.tf` configuration, detects any configuration drift, and outputs an execution plan showing resources to create (`+`), update in-place (`~`), replace (`-/+`), or destroy (`-`) without mutating anything.
3. **`terraform apply`:** Executes the approved execution plan via provider API calls in dependency order, provisions or updates the real resources, and writes the updated resource mappings and outputs into `terraform.tfstate`.
4. **`terraform destroy`:** Computes the reverse-dependency plan for all resources tracked in `terraform.tfstate`, deletes those real-world resources via the provider, and clears them from the state file.

---

## Lab 4: Container Orchestration with Kubernetes (Deployment & Service)

### Explain the exact purpose of the following fields in your manifests:
- **`apiVersion`:** Specifies the Kubernetes API group and version used to parse the object schema (e.g., `apps/v1` for `Deployment`, `v1` for `Service`, `Secret`, `ConfigMap`).
- **`kind`:** Declares the Kubernetes resource type being defined (e.g., `Deployment`, `Service`).
- **`metadata`:** Holds identifying information about the object, including `name`, `namespace` (optional), and `labels` used for organization and selection.
- **`spec`:** Defines the desired state and configuration of the resource (whose schema depends on `kind`).
- **`replicas`:** Under a Deployment's `spec`, specifies the desired number of identical Pod instances the ReplicaSet controller must maintain at all times (e.g., `3` for `ssed-frontend`).
- **`selector`:** Defines label-matching rules (`matchLabels` in a Deployment, or key-value map in a Service) that identify which Pods the Deployment manages or which Pods a Service routes traffic to.
- **`template`:** Under a Deployment's `spec`, defines the Pod blueprint (`metadata.labels` + `spec.containers`) used by the controller whenever creating or replacing Pods.
- **Service `type`:** Determines how the Service is exposed (`ClusterIP` for internal cluster-only DNS/VIP routing like `ssed-backend-svc`; `NodePort` or `LoadBalancer` for external access like `ssed-frontend-svc`).
- **Service `port`:** The port exposed by the Service's virtual IP (`ClusterIP`) that callers connect to.
- **Service `targetPort`:** The port on the backing Pod container (`containerPort`) to which the Service forwards incoming traffic.

---

## Lab 5: Application Release Management with Helm Charts

### Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
- **`helm install`:** Renders Go templates (`templates/*.yaml`) using `values.yaml` (and `--set` overrides), submits the resulting Kubernetes manifests to the API server in the target namespace, and stores the release metadata and manifest snapshot as **Revision 1** (in a Kubernetes Secret).
- **`helm upgrade`:** Re-renders the templates with updated values/chart changes (e.g., `image.tag=2.0.0`), computes a three-way strategic merge diff against the live cluster and previous release, updates only changed resources (rolling out new Pods), and records **Revision 2**. With `--atomic`, Helm automatically reverts if readiness fails.
- **`helm rollback`:** Restores the cluster to the manifest and values of a specified earlier revision (e.g., `helm rollback ssed-release 1`).
  - **Revision Numbering During Rollback:** Helm revisions are **strictly monotonic and immutable**—rolling back to Revision 1 does **not** overwrite or delete Revision 1 or Revision 2. Instead, Helm creates a **new Revision 3** containing the configuration from Revision 1 and logs a description such as `Rollback to 1`, preserving a full audit trail.
- **`helm uninstall`:** Deletes all Kubernetes resources associated with the release (Deployments, Services, Pods) and removes the release history secrets from the namespace, leaving zero orphaned objects.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
- **Prometheus (Collection, Storage & Alert Evaluation):** Prometheus is a pull-based time-series monitoring system and TSDB. Its primary responsibilities are periodically scraping `/metrics` HTTP endpoints from targets (`backend:3000/metrics`, `node-exporter:9100`, `cadvisor:8080`), storing numeric time-series samples efficiently, providing the **PromQL** query engine, and evaluating alerting rules (`alerts.yml`) to track alert states (`inactive` → `pending` → `firing`).
- **Grafana (Visualization & Dashboards):** Grafana is a visualization and analytics UI layer. Its primary responsibility is connecting to data sources (such as Prometheus), executing PromQL queries across configurable time ranges, and rendering interactive dashboards (time-series graphs, gauges, tables) for real-time observability and incident analysis.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
1. **Detection via Metrics:** Instrumented services continuously emit quantitative telemetry—such as request counters (`http_requests_total` by `route` and `status`) and latency histograms (`http_request_duration_seconds_bucket`)—alongside host/container resource metrics (`node_cpu_seconds_total`, `container_memory_usage_bytes`). Prometheus scrapes these every few seconds into a queryable TSDB.
2. **Notification via Alerts:** Alerting rules continuously evaluate PromQL expressions against incoming metrics (e.g., p95 latency > 250ms or `up == 0` / 5xx rate > 0 for `10s`). When a threshold is breached, the alert transitions from `pending` to `firing` and notifies operators immediately without requiring someone to watch graphs 24/7.
3. **Diagnosis via Dashboards:** Once notified, engineers open Grafana dashboards to correlate signals side-by-side over the incident window—comparing request throughput spikes, p95 latency jumps, 5xx error bursts, and CPU/memory saturation—to pinpoint whether the root cause is a traffic surge, a slow downstream query, resource exhaustion, or a crashed service instance.
