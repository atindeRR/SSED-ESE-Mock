# SSED Practical Assignment — Written Answers (`SUBMISSION.md`)

**Course:** AI316B – Software System Engineering and DevOps  
**Application:** TaskFlow (React + Express + PostgreSQL + Redis)

---

## Lab 1: Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx)

### Q1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?

A user-defined bridge network (such as `app-net` / `ssed-app-net` defined in `docker-compose.yml` with `driver: bridge`) is strongly preferred over Docker's legacy default `bridge` network for four main reasons:

1. **Built-in Automatic DNS Service Discovery:** Containers attached to a user-defined bridge network can resolve each other by service name or container name (for example, Nginx in `frontend` resolves `http://backend:3000`, and Express in `backend` resolves `postgres:5432` and `redis:6379`). On the default `bridge` network, containers can only communicate via unstable IP addresses unless legacy `--link` flags are used.
2. **Network Isolation and Security Segmentation:** Only containers explicitly attached to `ssed-app-net` can communicate on that subnet. Unrelated containers running on the default `bridge` network cannot sniff or reach `backend`, `postgres`, or `redis`.
3. **Zero Host-Port Exposure for Internal Tiers:** Because `frontend` reaches `backend:3000` and `backend` reaches `postgres:5432` and `redis:6379` over the internal bridge, `backend`, `postgres`, and `redis` do not need any `ports:` mapping to the host machine.
4. **Dynamic Attach/Detach and Scoped Configuration:** Containers can be connected or disconnected from a user-defined bridge at runtime (`docker network connect`), and custom subnets/gateways/MTU options can be configured per network without affecting other stacks.

---

### Q2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.

In TaskFlow, the `frontend` container runs Nginx (`nginx:1.27-alpine`) on port `80` as the single external entry point (`http://127.0.0.1:80`). Instead of forcing the browser to connect directly to the Express API on port `3000` (which would expose the backend port and cause cross-origin issues), Nginx handles two roles configured in `frontend/nginx.conf`:

1. **Static File Serving:** Requests for `/` and frontend assets are served directly from `/usr/share/nginx/html` (the compiled Vite/React `dist/` bundle), with `try_files $uri $uri/ /index.html;` supporting client-side SPA routing.
2. **Reverse Proxying:** Requests matching `location /api/` or `location /health` are intercepted by Nginx and forwarded internally over `ssed-app-net` to `http://backend:3000/api/` and `http://backend:3000/health`. To the client, everything appears to come from a single origin (`localhost:80`), while the backend stays hidden inside the private Docker network.

**Purpose of the Four Forwarded Client Headers:**
When Nginx opens a new TCP connection to `backend:3000`, the backend would otherwise see Nginx's internal bridge IP and HTTP host instead of the original client's metadata. The four `proxy_set_header` directives preserve that context:
- `proxy_set_header Host $host;` — Preserves the original `Host` header requested by the client (needed for virtual hosting, link generation, and host validation).
- `proxy_set_header X-Real-IP $remote_addr;` — Passes the immediate client's actual IP address rather than Nginx's container IP, enabling accurate access logging, auditing, and rate limiting.
- `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` — Appends the client IP to the comma-separated proxy chain so the backend can trace every hop if multiple proxies or load balancers sit in front.
- `proxy_set_header X-Forwarded-Proto $scheme;` — Tells the backend whether the original client connected via `http` or `https`, which is essential when generating redirect URLs, secure cookies, or HSTS/TLS checks.

---

## Lab 2: Container Image Publishing & VM Deployment (Local Registry & Local VM)

### Q1. Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.

Moving a container image from a developer workstation to a remote Ubuntu VM involves six end-to-end stages:

1. **Build and Semantically Tag Images Locally:**  
   Build immutable, version-tagged images rather than `:latest` so deployments are reproducible and traceable:
   ```bash
   docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend
   docker build -t localhost:5000/ssed-backend:1.0.0 ./backend
   ```
2. **Start / Authenticate with a Container Registry and Push:**  
   Run a registry reachable by both host and VM (e.g., `registry:2` on port `5000`, or Docker Hub/GHCR) and push both images:
   ```bash
   docker push localhost:5000/ssed-frontend:1.0.0
   docker push localhost:5000/ssed-backend:1.0.0
   ```
3. **Provision and Harden the Remote VM:**  
   Launch the Ubuntu VM (via Vagrant/VirtualBox or Multipass), install Docker Engine, and configure UFW so only SSH (`22`) and HTTP (`80`) are allowed inbound (`sudo ufw allow OpenSSH && sudo ufw allow 80/tcp && sudo ufw enable`).
4. **Configure Registry Reachability on the VM:**  
   Inside the VM, `localhost:5000` points to the VM itself, not the host. If using a host-hosted HTTP registry (`192.168.56.1:5000`), add `{"insecure-registries": ["192.168.56.1:5000"]}` to `/etc/docker/daemon.json` on the VM and restart Docker (for HTTPS cloud registries like Docker Hub, use `docker login` instead).
5. **Pull Images and Create Internal Network on the VM:**  
   Pull `192.168.56.1:5000/ssed-backend:1.0.0`, `192.168.56.1:5000/ssed-frontend:1.0.0`, `postgres:16-alpine`, and `redis:7-alpine`, and create a custom bridge network (`taskflow-vm-net`).
6. **Run Containers in Detached Mode with Port Isolation:**  
   Start `postgres`, `redis`, and `backend` on `taskflow-vm-net` with **no `-p` host port bindings** (remembering that Docker `iptables` rules bypass `ufw`, so omitting `-p` is critical to keep `3000`, `5432`, and `6379` unreachable externally). Start `frontend` with `-d -p 80:80 --restart unless-stopped`, then verify `http://<VM_IP>` from the host browser and inspect `docker ps` over SSH.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### Q1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.

- **Declarative Infrastructure Provisioning:**  
  Instead of writing imperative shell scripts that describe *how* to execute commands step-by-step (which break when run twice or when partial failures occur), Terraform HCL files (`./terraform/*.tf`) describe the **desired end state** of the infrastructure (`docker_network.app_net`, `docker_image.*`, `docker_container.*` for `postgres`, `redis`, `backend`, `frontend`, and `output "app_url"`). Terraform builds a dependency graph (DAG), compares the desired configuration against current reality, and automatically computes the minimal create/update/destroy actions needed to converge.
- **Role of Providers:**  
  Providers (such as `kreuzwerker/docker` declared in `terraform/providers.tf`) are plugins that translate Terraform's generic HCL resource model into concrete API calls against a target platform (Docker Engine API, VirtualBox, AWS, Kubernetes, etc.). `terraform init` downloads the exact provider binary matching the version constraints (`~> 3.0`).
- **Role of the State File (`terraform.tfstate`):**  
  The state file maps each logical resource block in `.tf` files (e.g., `docker_container.frontend`) to its real-world resource ID and attributes in Docker. Terraform uses state to detect drift during `plan`, determine update vs. replacement diffs, track dependencies for safe destruction order, and store sensitive metadata (which is why `*.tfstate` and `.terraform/` are excluded in `.gitignore`).

---

### Q2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?

1. **`terraform init`:**  
   Initializes the working directory (`./terraform`), reads `required_providers`, downloads and installs provider plugins (into `.terraform/`), initializes the backend for state storage, and creates/verifies `.terraform.lock.hcl`.
2. **`terraform plan`:**  
   Refreshes the current state against real infrastructure, compares `.tf` desired configuration with the state file, and outputs an execution plan showing `+` (create), `~` (update in-place), `-/+` (replace), or `-` (destroy) without making any changes. With `-detailed-exitcode`, exit code `0` confirms zero drift (idempotency), `1` indicates an error, and `2` indicates pending changes.
3. **`terraform apply`:**  
   Executes the approved execution plan against the provider APIs in dependency order (e.g., creating `tf-taskflow-net` before `postgres`/`redis`, then `backend`, then `frontend`), updates `terraform.tfstate`, and prints defined `output` values such as `app_url`.
4. **`terraform destroy`:**  
   Computes the reverse dependency graph from `terraform.tfstate` and deletes all Terraform-managed resources cleanly (`frontend` → `backend` → `postgres`/`redis` → `tf-taskflow-net`), leaving zero resources in state (`terraform state list` becomes empty) while keeping `keep_locally = true` images intact.

---

## Lab 4: Container Orchestration with Kubernetes (Deployment & Service)

### Q1. Explain the exact purpose of the following fields in your manifests: `apiVersion`, `kind`, `metadata`, `spec`, `replicas`, `selector`, `template`, Service `type`, `port`, and `targetPort`.

In our `./k8s/` manifests (`frontend.yaml`, `backend.yaml`, `postgres.yaml`, `redis.yaml`):

- **`apiVersion`:** Specifies the Kubernetes API group and version used to parse the resource schema (e.g., `apps/v1` for `Deployment`, `v1` for `Service`, `ConfigMap`, and `Secret`).
- **`kind`:** Identifies the Kubernetes object type being declared (e.g., `Deployment`, `Service`, `ConfigMap`, `Secret`).
- **`metadata`:** Holds identifying attributes for the object, such as `name` (`ssed-frontend`, `ssed-frontend-svc`, `ssed-backend-svc`), `labels`, and optionally `namespace`.
- **`spec`:** Defines the desired state of the resource — for a `Deployment`, replica count, selector, and Pod template; for a `Service`, type, selector, and port mappings.
- **`replicas`:** Sets the desired number of identical Pod instances maintained continuously by the Deployment's ReplicaSet controller (e.g., `replicas: 3` on `ssed-frontend` for high availability and self-healing when a Pod is deleted).
- **`selector`:** Defines label-matching rules (`matchLabels: { app: ssed-frontend }` in a Deployment, or `selector: { app: ssed-frontend }` in a Service) so controllers and Services know exactly which Pods they own or route traffic to.
- **`template`:** The Pod blueprint embedded inside `Deployment.spec` (`metadata.labels` + `spec.containers`) used by the ReplicaSet to create new Pods whenever scaling up or replacing a terminated Pod.
- **Service `type`:** Determines how the Service is exposed:
  - `ClusterIP` (used on `ssed-backend-svc`, `backend`, `postgres`, `redis`) exposes a stable internal virtual IP reachable only inside the cluster.
  - `NodePort` (used on `ssed-frontend-svc` with `nodePort: 30080`) exposes the Service on a static port across cluster nodes so external clients can connect, while `LoadBalancer` provisions an external cloud/local load balancer.
- **`port`:** The port exposed **by the Service** itself (e.g., `port: 80` on `ssed-frontend-svc`, `port: 3000` on `ssed-backend-svc`), which clients and other cluster Pods connect to.
- **`targetPort`:** The actual port inside the destination **container** where the Service forwards traffic (matching `containerPort: 80` on `ssed-frontend` and `containerPort: 3000` on `ssed-backend`).

---

## Lab 5: Application Release Management with Helm Charts

### Q1. Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.

Helm packages Kubernetes manifests into a versioned chart (`./helm/ssed-makeup/`) with Go templates (`templates/*.yaml`) driven by `values.yaml`. Each deployment creates a **Release** (`ssed-release`) whose state and rendered manifests are stored as revision Secrets inside the release namespace:

1. **`helm install`:** Renders the chart templates with `values.yaml` (and any `--set` overrides like `image.tag=1.0.0`), submits the Kubernetes objects to the API server, and records **Revision 1** with status `deployed`.
2. **`helm upgrade`:** Renders the updated chart/values (for example, `--set image.tag=2.0.0 --atomic`), computes a 3-way strategic merge patch against the live cluster and previous release, updates the Deployment/Pods in a rolling fashion, marks Revision 1 as `superseded`, and records **Revision 2** as `deployed`. With `--atomic`, Helm automatically reverts if Pods fail readiness within `--timeout`.
3. **`helm rollback`:** Reverts the release back to an earlier snapshot (e.g., `helm rollback ssed-release 1`). **Crucial revision numbering behavior:** Helm **never overwrites or deletes** historical revisions. Instead, rolling back to Revision 1 creates a **new monotonically incremented revision — Revision 3** — whose manifest contents match Revision 1 (`1.0.0`), while Revision 2 becomes `superseded` and Revision 3 records a description like `Rollback to 1`. This preserves a complete immutable audit trail.
4. **`helm uninstall`:** Deletes all Kubernetes resources tracked by the active release (Deployments, Pods, Services, ConfigMaps, Secrets) and removes the release history (unless `--keep-history` is specified), leaving zero orphaned resources.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### Q1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.

- **Prometheus (Collection, Storage & Alert Evaluation Engine):**  
  Prometheus is a pull-based time-series database (TSDB) and alerting engine. Its primary responsibilities are:
  1. Periodically scraping `/metrics` HTTP endpoints from configured targets (`backend:3000/metrics`, `node-exporter:9100`, `cadvisor:8080`, `localhost:9090`).
  2. Storing numeric time-series samples efficiently with dimensional labels (`method`, `route`, `status`, `job`).
  3. Providing the **PromQL** query engine and continuously evaluating alerting rules (`./monitoring/alerts.yml`) to transition alerts across `inactive` → `pending` → `firing`.
- **Grafana (Visualization & Unified Observability UI):**  
  Grafana does not scrape targets or store raw metrics itself. Its primary responsibilities are:
  1. Connecting to data sources such as Prometheus (`http://prometheus:9090`, provisioned in `./monitoring/grafana/provisioning/datasources/datasource.yml`).
  2. Executing PromQL queries against Prometheus and rendering interactive time-series graphs, gauges, and tables in dashboards (`taskflow-observability.json`).
  3. Enabling engineers to correlate application throughput, latency percentiles, HTTP errors, and host/container CPU & memory on a single pane of glass.

---

### Q2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.

Metrics, alerts, and dashboards form a closed observability loop:

1. **Detect (Metrics):**  
   The TaskFlow backend (`backend/src/metrics.js`) instruments every HTTP request with two core metrics: `http_requests_total` (counter labeled by `method`, `route`, `status`) and `http_request_duration_seconds` (histogram buckets), while `node-exporter` and `cadvisor` emit host/container CPU and memory metrics. Prometheus scrapes these every `15s` so even short spikes or intermittent 5xx bursts are captured in the TSDB.
2. **Notify (Alerts):**  
   Because engineers cannot watch dashboards 24/7, Prometheus evaluates rules in `monitoring/alerts.yml`:
   - `TaskFlowHighRequestLatency` fires if `histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket[5m])) by (le, route)) > 0.5` persists for `1m`.
   - `TaskFlowBackendDown` fires if `up{job="taskflow-backend"} == 0` for `30s`.
   - `TaskFlowHighHttpErrorRate` fires when 5xx responses exceed 5% of total traffic for `1m`.  
   When conditions cross thresholds (`pending` → `firing`), alerts notify on-call responders via Alertmanager/webhooks/Slack/PagerDuty.
3. **Diagnose (Dashboards):**  
   Once alerted, responders open the Grafana **TaskFlow Observability Dashboard** to pinpoint root cause:
   - Compare **Request Throughput** against **Response Latency (p95)** to see whether latency jumped due to a traffic spike or a slow database/Redis query on a specific `route`.
   - Inspect **HTTP Error Rate (4xx/5xx)** to distinguish client validation errors (`400`/`401`) from server failures (`500`/`503`).
   - Correlate with **CPU Utilization** and **Memory Utilization** panels to check whether resource saturation or OOM throttling caused the slowdown or intermittent crash.
