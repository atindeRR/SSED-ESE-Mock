# Written Conceptual Answers — SSED-ESE-Mock (`TaskFlow`)

---

## Lab 1: Multi-Container Networking & Reverse Proxy

### Q1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
1. **Automatic DNS Resolution**: Containers attached to a user-defined bridge network (`taskflow-app-net`) automatically resolve each other by service or container name (for example, `frontend` resolves `backend:3000`, and `backend` resolves `postgres:5432` and `redis:6379`) via Docker's embedded DNS server (`127.0.0.11`). On the default `bridge` network, containers can only communicate by IP address unless legacy `--link` flags are used.
2. **Network Isolation & Segmentation**: User-defined bridges isolate application traffic from unrelated containers running on the default `bridge` network, reducing blast radius and preventing accidental port or hostname collisions.
3. **Dynamic Attachment & Detachment**: Containers can be connected (`docker network connect`) and disconnected (`docker network disconnect`) at runtime without restarting them, enabling tools like Prometheus in Lab 6 to join `taskflow-app-net` dynamically.
4. **Custom Subnet & Gateway Control**: User-defined bridges allow explicit driver configuration, custom IPAM subnets, and network aliases.

### Q2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
In our Lab 1 setup (`frontend/nginx.conf`), Nginx serves two roles on container port `80`:
1. **Static Asset Server**: Serves the compiled React SPA (`/usr/share/nginx/html`) with `try_files $uri $uri/ /index.html` for client-side routing.
2. **Reverse Proxy**: Intercepts requests matching `/api/` and `/health` and forwards them upstream over the internal bridge network to `http://backend:3000`, keeping the Express backend (`3000`), PostgreSQL (`5432`), and Redis (`6379`) completely unexposed on the host.

**Purpose of Forwarding Client Headers**:
Without forwarding headers, the backend sees the TCP connection as originating from Nginx's container IP and internal `backend:3000` host. Setting these four directives preserves the original client context:
- `proxy_set_header Host $host;` — Preserves the original `Host` header requested by the client (needed for virtual hosting, CORS/cookie domain checks, and absolute URL generation).
- `proxy_set_header X-Real-IP $remote_addr;` — Passes the immediate client IP address to the backend for access logging and per-IP rate limiting.
- `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` — Appends the client IP to the proxy chain list so downstream services can trace the originating client across multiple hops.
- `proxy_set_header X-Forwarded-Proto $scheme;` — Informs the backend whether the client originally connected via `http` or `https` (critical when TLS termination occurs at the proxy).

---

## Lab 2: Container Image Publishing & VM Deployment

### Q1. Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build with Explicit Semantic Versioning**: Build the application images locally with deterministic SemVer tags (e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`), avoiding mutable `:latest` tags.
2. **Authenticate / Configure Registry Access**: Ensure the target container registry (`registry:2` on port `5000` or Docker Hub/GHCR) is running and reachable. For local HTTP registries, configure `insecure-registries` in `/etc/docker/daemon.json` on both the build host and the target VM.
3. **Push Images to the Registry**: Upload image layers and OCI manifests using `docker push <registry>/<repo>:<tag>` and verify the manifest via `curl` against `/v2/<repo>/manifests/<tag>` or `docker manifest inspect`.
4. **Provision & Harden the Target VM**: Boot the Linux VM, install Docker Engine (`docker.io`), and configure firewall rules (`ufw allow OpenSSH`, `ufw allow 80/tcp`, `ufw enable`) while leaving internal ports (`3000`, `5432`, `6379`) unpublished so Docker does not bypass `ufw`.
5. **Pull Images on the VM**: SSH into the VM and pull the versioned images from the registry (`docker pull <HOST_IP>:5000/ssed-frontend:1.0.0`).
6. **Configure Network, Env, and Run in Detached Mode**: Create an isolated Docker bridge network on the VM, inject runtime secrets via an `--env-file` (`.env` with `DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), start Postgres/Redis/Backend without host `ports:`, and start Frontend publishing only `-p 80:80` in detached mode (`-d --restart unless-stopped`).
7. **Verify Health & Isolation**: Confirm HTTP `200` on `http://<VM_IP>/health` and verify restricted ports remain closed from the host.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### Q1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
- **Declarative Provisioning**: Rather than scripting imperative step-by-step commands, Terraform HCL describes the *desired end state* of infrastructure (networks, volumes, containers, labels, ports). Terraform constructs a Directed Acyclic Graph (DAG) of resource dependencies and automatically computes the minimal create, update, or destroy actions needed to converge live infrastructure to the declared configuration.
- **Role of Providers**: Providers (such as `kreuzwerker/docker` and `hashicorp/random`) are plugins downloaded during `terraform init` that translate HCL resource schemas into concrete API calls against target platforms (Docker Engine socket, VirtualBox, AWS, Kubernetes, etc.).
- **Role of the State File (`terraform.tfstate`)**: The state file maps logical HCL resource addresses (e.g., `docker_container.backend`) to real-world resource IDs and stores attribute metadata and dependency order. Terraform compares desired HCL, refreshed real-world state, and `terraform.tfstate` during `plan` to detect drift and ensure idempotency. Because state can store sensitive values (such as generated `random_password` results), it must never be committed to Git.

### Q2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
1. **`terraform init`**: Initializes the working directory, configures the state backend, downloads required provider plugins (`kreuzwerker/docker`, `hashicorp/random`), and writes `.terraform.lock.hcl` to pin exact provider versions.
2. **`terraform plan`**: Refreshes current infrastructure state against live APIs, compares it to the HCL configuration, and outputs a dry-run execution plan showing additions (`+`), in-place updates (`~`), replacements (`-/+`), or deletions (`-`) without mutating resources. Returns exit code `0` when zero drift exists (`-detailed-exitcode`).
3. **`terraform apply`**: Executes the planned operations in dependency order (parallelizing independent branches of the DAG), updates `terraform.tfstate`, and prints evaluated `output` values.
4. **`terraform destroy`**: Computes the reverse dependency graph and tears down all resources tracked in `terraform.tfstate` cleanly, leaving zero orphaned infrastructure.

---

## Lab 4: Container Orchestration with Kubernetes

### Q1. Explain the exact purpose of the following fields in your manifests: `apiVersion`, `kind`, `metadata`, `spec`, `replicas`, `selector`, `template`, Service `type`, `port`, and `targetPort`.
- **`apiVersion`**: Identifies the Kubernetes API group and version schema used to parse the manifest (e.g., `apps/v1` for `Deployment`, `v1` for `Service`, `ConfigMap`, `Secret`, and `PersistentVolumeClaim`).
- **`kind`**: Specifies the Kubernetes object type being declared (e.g., `Deployment`, `Service`, `ConfigMap`, `Secret`).
- **`metadata`**: Holds object identity and organizational attributes such as `name`, optional `namespace`, `labels`, and `annotations`.
- **`spec`**: Defines the desired state configuration for the resource (controlled and reconciled continuously by Kubernetes controllers).
- **`replicas`**: (Inside `Deployment.spec`) Sets the desired number of identical Pod instances (e.g., `3` for `ssed-frontend`) maintained by the ReplicaSet controller for high availability and self-healing.
- **`selector`**: (Inside `Deployment.spec.selector.matchLabels` or `Service.spec.selector`) Defines the label key-value criteria used to match and manage Pods (in a Deployment) or route traffic to matching Pod IPs (in a Service's Endpoints/EndpointSlices).
- **`template`**: (Inside `Deployment.spec.template`) The Pod blueprint containing `metadata.labels` (which must satisfy `spec.selector.matchLabels`) and `spec.containers` used whenever new Pods are created or replaced.
- **Service `type`**: Determines how the Service is exposed:
  - `ClusterIP` (used for `ssed-backend-svc`, `postgres`, `redis`): Internal cluster-only virtual IP.
  - `NodePort` (used for `ssed-frontend-svc`): Exposes the Service on a static port (`30080`) across every cluster node in addition to a ClusterIP.
  - `LoadBalancer`: Provisions an external cloud or metal load balancer on top of NodePort.
- **`port`**: The port number on which the Kubernetes `Service` itself listens (e.g., `80` on `ssed-frontend-svc`, `3000` on `ssed-backend-svc`).
- **`targetPort`**: The container port inside the selected backend Pod to which the Service forwards incoming traffic (e.g., `80` for Nginx, `3000` for Express).

---

## Lab 5: Application Release Management with Helm Charts

### Q1. Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
Helm packages parameterized Kubernetes manifests as a **Chart** (`Chart.yaml`, `values.yaml`, `templates/`) and stores release metadata and rendered manifests inside Kubernetes `Secret` objects (`sh.helm.release.v1.<release>.v<N>`) in the target namespace:
1. **`helm install`**: Evaluates Go templates against `values.yaml` (and any `--set` / `-f` overrides), creates Kubernetes resources in the release namespace, and records **Revision 1** (`status: deployed`).
2. **`helm upgrade`**: Re-renders templates with updated values (e.g., `image.tag=2.0.0`), computes a three-way strategic merge patch against the previous release and live cluster state, performs a rolling update, and records **Revision 2** (`--atomic` automatically rolls back if health checks fail before `--timeout`).
3. **`helm rollback <release> <rev>`**: Restores the manifest snapshot from the target historical revision (e.g., Revision 1 with `1.0.0`), updating Kubernetes objects back to that state. **Revision Numbering Behavior**: Helm never overwrites or deletes historical revisions during a rollback; instead, it creates a **new monotonically increasing revision** (e.g., **Revision 3**, with description `Rollback to 1`) so the full audit trail remains immutable.
4. **`helm uninstall`**: Deletes all Kubernetes resources belonging to the release and purges the release history secrets cleanly, leaving zero orphaned Deployments or Services.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### Q1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
- **Prometheus (Collection, Storage & Alert Evaluation Engine)**:
  - Periodically scrapes (`pull` model) HTTP metrics endpoints (`/metrics`) from targets (`backend:3000`, `node-exporter:9100`, `cadvisor:8080`).
  - Stores numeric time-series data in a local TSDB indexed by metric name and label sets.
  - Evaluates PromQL queries and continuous alerting rules (`alerts.yml`), tracking alert transitions (`inactive` -> `pending` -> `firing`) and forwarding firing alerts to Alertmanager.
- **Grafana (Visualization & Unified Observability UI)**:
  - Connects to Prometheus (and other backends) as a provisioned data source (`http://prometheus:9090`).
  - Executes PromQL queries on configurable refresh intervals to render interactive time-series graphs, gauges, heatmaps, and tables across multi-panel dashboards for human operators.

### Q2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
1. **Metrics (Telemetry Foundation)**: Instrumentation in `backend/src/metrics.js` emits `http_requests_total` (counter labeled by `method`, `route`, `status`) and `http_request_duration_seconds` (histogram buckets), alongside infrastructure metrics from Node Exporter (`node_cpu_seconds_total`, `node_memory_*`) and cAdvisor (`container_cpu_usage_seconds_total`, `container_memory_working_set_bytes`).
2. **Alerts (Automated Detection & Notification)**: Prometheus continuously evaluates SLO alert rules (`TaskFlowHighLatency` on p95 > 250ms, `TaskFlowBackendDown` on `up == 0`, `TaskFlowHttp5xxErrors` on 5xx rate > 0). When a threshold is breached for the `for:` duration, the alert transitions from `pending` to `firing`, triggering automated incident notification without requiring an engineer to watch graphs continuously.
3. **Dashboards (Triage & Root-Cause Diagnosis)**: Once notified, engineers open the Grafana dashboard (`TaskFlow End-to-End Observability`) to correlate the exact spike in p95 latency or 5xx error rate against request throughput and container/host CPU and memory saturation, pinpointing whether the fault is traffic overload, a crashing backend container, or host resource contention.
