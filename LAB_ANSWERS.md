# Written Conceptual Answers — AI316B DevOps Labs (TaskFlow)

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
- **Automatic DNS resolution:** User-defined bridge networks include Docker's embedded DNS server, allowing containers to resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) rather than fragile IP addresses or deprecated `--link` flags. The default `bridge` network only supports communication by IP address.
- **Network isolation:** Containers attached to a specific user-defined bridge network (`app-net`) are isolated from unrelated containers running on the default bridge or other custom networks.
- **Dynamic attach/detach:** Containers can be connected to or disconnected from user-defined bridge networks on the fly without recreating the container.
- **Configurable subnet/gateway/MTU:** You can customize IPAM settings and network options per application stack.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
- **Reverse proxy role:** Nginx listens on the public entry point (port `80`), serves the compiled React SPA static files (`/`), and intercepts requests for `/api/` and `/health`, forwarding them over the internal Docker bridge network to `http://backend:3000`. The backend, PostgreSQL, and Redis never publish host ports and remain unreachable directly from outside.
- **Purpose of forwarding client headers:** Without explicit `proxy_set_header` directives, the backend sees the TCP connection coming from the Nginx container's IP and internal `Host` header (`backend:3000`). Forwarding these headers preserves client context:
  - `Host $host`: Preserves the original domain/host requested by the client (needed for virtual hosts, link generation, and CORS/cookie checks).
  - `X-Real-IP $remote_addr`: Passes the actual client IP address for accurate access logging, rate limiting, and geolocation.
  - `X-Forwarded-For $proxy_add_x_forwarded_for`: Maintains the full chain of client and proxy IP addresses across multi-hop proxies.
  - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client connection used `http` or `https` (critical for secure cookies and redirect URLs).

---

## Lab 2: Container Image Publishing & VM Deployment

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build with explicit semantic version tags:** Build the application images locally using deterministic tags (avoiding `:latest`), e.g. `docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend` and `localhost:5000/ssed-backend:1.0.0`.
2. **Start/configure the registry:** Run a container registry (`registry:2` on port `5000` or Docker Hub) and ensure both the host and target VM Docker daemons trust the registry (`insecure-registries` if HTTP on a private network).
3. **Push images to the registry:** Execute `docker push` so the image layers and OCI manifests are stored and addressable remotely.
4. **Provision and harden the VM:** Boot the Linux VM with Docker installed, configure `ufw` to permit only SSH (`OpenSSH`) and web traffic (`80/tcp`), and ensure internal service ports (`3000`, `5432`, `6379`) remain unpublished so Docker does not bypass `ufw`.
5. **Pull and run on the VM:** SSH into the VM, supply runtime environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), `docker pull` the tagged images from the registry, and start the stack in detached mode (`docker compose up -d`), exposing only port `80`.
6. **Verify:** Confirm containers are `Up` via `docker ps`, test HTTP responses at `http://<VM_IP>`, and confirm restricted ports are unreachable from external hosts.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
- **Declarative provisioning:** In HCL, you declare the desired end state of your infrastructure (networks, containers, volumes, ports, labels) rather than scripting imperative step-by-step commands. Terraform builds a dependency graph (DAG), compares the desired configuration against current reality, and computes the minimal ordered actions needed to converge.
- **Providers:** Plugins (e.g., `kreuzwerker/docker`, `hashicorp/aws`) that translate Terraform's HCL resource blocks into API calls against the target platform's control plane and report back resource attributes.
- **State file (`terraform.tfstate`):** Maps HCL resource blocks to real-world resource IDs and stores metadata, dependencies, and attribute snapshots. Terraform uses state to detect drift, compute diffs during `plan`, and safely destroy or update only managed resources.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
- **`terraform init`:** Initializes the working directory, downloads the required provider plugins (`.terraform/`), sets up the state backend, and writes `.terraform.lock.hcl`.
- **`terraform plan`:** Reads the `.tf` files, refreshes real infrastructure attributes against the state file, and computes a dry-run execution plan showing what will be created (`+`), updated in-place (`~`), replaced (`-/+`), or destroyed (`-`) without mutating anything.
- **`terraform apply`:** Executes the approved execution plan in dependency order via provider APIs, creating/updating/deleting resources and writing the updated mappings to `terraform.tfstate`.
- **`terraform destroy`:** Computes the reverse-dependency plan for all resources tracked in `terraform.tfstate` and deletes them cleanly, leaving an empty state (`0` resources).

---

## Lab 4: Container Orchestration with Kubernetes

### Explain the exact purpose of the following fields in your manifests:
- **`apiVersion`:** Specifies the Kubernetes API group and version used to parse the object schema (e.g., `apps/v1` for `Deployment`, `v1` for `Service`).
- **`kind`:** Declares the resource type being created (e.g., `Deployment`, `Service`, `ConfigMap`, `Secret`).
- **`metadata`:** Identifies the object via `name`, `namespace`, `labels`, and `annotations`.
- **`spec`:** Defines the desired state and configuration of the resource (whose schema depends on `kind`).
- **`replicas`:** Number of identical Pod instances the Deployment's ReplicaSet controller must maintain running at all times.
- **`selector`:** Label query (`matchLabels` on Deployment, or key-value map on Service) defining which Pods belong to and are managed or targeted by the resource.
- **`template`:** The Pod specification blueprint (`metadata.labels` + `spec.containers`) used by the Deployment/ReplicaSet whenever new Pods are created or replaced.
- **Service `type`:** Determines how the Service is exposed: `ClusterIP` (internal cluster-only virtual IP), `NodePort` (exposes a static port on every cluster node), or `LoadBalancer` (provisions an external cloud/local load balancer).
- **`port`:** The port number exposed on the Service's virtual IP (`ClusterIP`) that callers connect to.
- **`targetPort`:** The actual container port on the backing Pods to which the Service forwards incoming traffic.

---

## Lab 5: Application Release Management with Helm Charts

### Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
- **Release management:** Helm combines a Chart's Go templates (`templates/`) with environment values (`values.yaml` + `--set` overrides), renders complete Kubernetes YAML manifests, applies them to the target namespace, and stores a compressed release record (manifest + values + status) as a Kubernetes `Secret` per revision.
- **`install`:** Creates a new named release at **Revision 1** (`status: deployed`) and deploys all rendered Kubernetes objects.
- **`upgrade`:** Renders updated templates/values, patches only the changed Kubernetes resources (supporting `--atomic` rollback on failure), and creates **Revision 2** (incrementing the revision counter).
- **`rollback`:** Re-applies the rendered manifests from a specified historical revision (e.g., Revision 1). **Revision numbering is strictly monotonic and append-only**: rolling back Revision 2 to Revision 1 does **not** overwrite or delete Revision 1 or 2—instead, Helm records the rollback as **Revision 3** (`Rollback to 1`), preserving a complete audit trail.
- **`uninstall`:** Deletes all Kubernetes resources belonging to the release and purges the release history Secrets so zero orphaned Deployments, Pods, or Services remain.

---

## Lab 6: Observability, Alerting & Dashboards

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
- **Prometheus (Metrics Collection, Storage & Alert Evaluation):** A pull-based time-series database (TSDB) and monitoring engine. Its primary responsibility is scraping `/metrics` endpoints on a schedule, storing numeric time-series data, executing PromQL queries, and evaluating alerting rules to detect threshold breaches.
- **Grafana (Visualization & Dashboards):** A visualization and analytics UI layer. Its primary responsibility is connecting to data sources like Prometheus, running PromQL queries, and rendering real-time graphs, heatmaps, stats, and dashboards for human operators.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
1. **Metrics (Detection telemetry):** Instrumented services (`/metrics`), host exporters (`node-exporter`), and container exporters (`cadvisor`) continuously expose quantitative signals—counters (`http_requests_total`), histograms (`http_request_duration_seconds_bucket`), gauges (`up`), and resource utilization.
2. **Alerts (Automated notification):** Prometheus continuously evaluates PromQL alert rules (e.g., P95 latency > 0.5s or `up == 0` or 5xx rate > 0) over sliding windows (`rate(...[1m])`). When thresholds stay breached for the `for:` duration, alerts transition from `inactive` → `pending` → `firing`, notifying on-call engineers before users report outages.
3. **Dashboards (Diagnosis & root-cause correlation):** Once alerted, operators inspect Grafana dashboards correlating request throughput, P95 latency, HTTP 5xx error rates, and container CPU/memory usage side-by-side over the incident window to isolate whether slowness or failures stem from traffic spikes, CPU throttling, memory leaks/OOMs, or an upstream dependency outage.
