# Written Conceptual Answers — SSED Lab Manual (AI316B)

## Lab 1: Multi-Container Networking & Reverse Proxy

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS service discovery:** Containers on a user-defined bridge network can resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) via Docker's embedded DNS server (`127.0.0.11`), whereas the default `bridge` network requires deprecated `--link` flags or fragile container IPs.
   - **Network isolation & scoping:** Each user-defined bridge isolates traffic to only the containers attached to it, preventing unrelated containers on the host from reaching internal services.
   - **Dynamic attachment & custom configuration:** Containers can be connected/disconnected at runtime and configured with custom subnets/gateways cleanly.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx sits at the edge on port `80` (`frontend` container), serving static React assets for `/` directly and proxying `/api/` and `/health` requests over the internal `ssed-app-net` bridge network to `http://backend:3000`. The backend (`3000`), PostgreSQL (`5432`), and Redis (`6379`) never publish host ports.
   - Forwarding client headers ensures the backend knows the true client context instead of seeing only Nginx's container IP:
     - `Host $host`: Preserves the original `Host` header requested by the client.
     - `X-Real-IP $remote_addr`: Passes the immediate client IP address.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing/rate-limiting.
     - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client connection used `http` or `https`.

---

## Lab 2: Container Image Publishing & VM Deployment

1. **Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
   1. **Build & Tag:** Build images locally with immutable semantic version tags (avoiding `:latest`), e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`.
   2. **Push to Registry:** Start/authenticate with the container registry (`registry:2` on `:5000` or Docker Hub) and push the tagged images (`docker push`).
   3. **Prepare Target VM:** Provision the Ubuntu VM, install Docker, configure the host firewall (`ufw allow OpenSSH`, `ufw allow 80/tcp`, `ufw enable`), and (for a local insecure registry) add `<HOST_IP>:5000` to the VM's `/etc/docker/daemon.json` under `insecure-registries`.
   4. **Pull & Run Detached:** Transfer `.env` / `init.sql` / `docker-compose.vm.yml`, run `docker compose pull` and `docker compose up -d` with only port `80` published so backend/DB/cache stay isolated on the internal bridge network.
   5. **Verify:** Confirm containers are `Up` via `docker ps` over SSH, test `http://<VM_IP>` from the host, and confirm restricted ports (`3000`, `5432`, `6379`) are unreachable externally.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative model:** You declare the desired end-state resources in `.tf` files (`docker_network`, `docker_container`, `output`) rather than scripting imperative step-by-step commands; Terraform computes the dependency graph and execution plan to converge real infrastructure to that state.
   - **Providers:** Plugins (such as `kreuzwerker/docker`) that translate HCL resource definitions into API calls against the target platform (Docker Engine, VirtualBox, AWS, etc.).
   - **State file (`terraform.tfstate`):** Maps HCL resource blocks to real-world resource IDs and attributes, enabling drift detection, dependency ordering, incremental updates, and clean `destroy` operations. Because state can contain sensitive attributes, it is excluded from Git via `.gitignore`.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - `terraform init`: Initializes the working directory, downloads required provider plugins and modules, and configures the state backend.
   - `terraform plan`: Refreshes state against real infrastructure, compares desired HCL vs. current state, and outputs a dry-run diff (`+` create, `~` update, `-` destroy) without mutating resources (`-detailed-exitcode` returns `0` when zero drift exists).
   - `terraform apply`: Executes the planned API calls in dependency order to create/update/delete resources and updates `terraform.tfstate` and outputs.
   - `terraform destroy`: Tears down all resources tracked in the current state in reverse dependency order and clears them from `terraform.tfstate`.

---

## Lab 4: Container Orchestration with Kubernetes

**Purpose of core Kubernetes manifest fields:**
- `apiVersion`: Specifies the Kubernetes API group and version for the resource schema (e.g., `apps/v1` for Deployment, `v1` for Service).
- `kind`: Identifies the object type being created (`Deployment`, `Service`, `ConfigMap`, `Secret`).
- `metadata`: Holds identifying attributes such as `name`, `namespace`, and `labels`.
- `spec`: Defines the desired state and behavior of the object.
- `replicas`: Target number of identical Pod instances maintained continuously by the Deployment's ReplicaSet controller (minimum `3` for `ssed-frontend`).
- `selector`: Label query (`matchLabels` in Deployment, `selector` in Service) determining which Pods a Deployment manages or a Service routes traffic to.
- `template`: Pod specification blueprint used by the Deployment to stamp out new Pods (`metadata.labels` + `spec.containers`).
- `Service type`: Controls exposure scope—`ClusterIP` keeps `ssed-backend-svc` internal to the cluster, while `NodePort` (or `LoadBalancer`) exposes `ssed-frontend-svc` externally on each node's IP (`30080`).
- `port`: The port on which the Kubernetes Service itself listens.
- `targetPort`: The container port on the backing Pods where Service traffic is forwarded (`80` for frontend Nginx, `3000` for backend Express).

---

## Lab 5: Application Release Management with Helm Charts

**How Helm manages application releases across operations and revision numbering on rollback:**
- `helm install`: Renders Go templates (`templates/`) with `values.yaml` (and `--set` overrides), applies the resulting manifests to the cluster, and stores the release metadata/manifests as **Revision 1** in Kubernetes Secrets.
- `helm upgrade`: Computes a new manifest set with updated values/tags (e.g., `image.tag=2.0.0`), applies a rolling update to changed resources, and records **Revision 2** (with `--atomic`, automatically rolling back if Pods fail readiness within the timeout).
- `helm rollback`: Reverts live cluster resources to the manifest/values snapshot of an earlier revision (e.g., Revision 1). Importantly, Helm **never overwrites** past revisions; it appends a **new monotonic revision** (e.g., **Revision 3**, with description `Rollback to 1`) to preserve a complete audit trail.
- `helm uninstall`: Removes all Kubernetes resources tracked by the release and deletes the release history records so zero orphaned Deployments, Pods, or Services remain.

---

## Lab 6: Observability, Alerting & Dashboards

1. **Differentiate between Prometheus and Grafana in a monitoring architecture.**
   - **Prometheus** is the **metrics collection, storage, query, and alerting engine**: it periodically scrapes HTTP `/metrics` endpoints (`backend:3000`, `node-exporter:9100`, `cadvisor:8080`), stores time-series data in its TSDB, evaluates PromQL expressions, and triggers alerting rules (`alerts.yml`).
   - **Grafana** is the **visualization and dashboarding layer**: it connects to Prometheus as a data source, executes PromQL queries across panels (throughput, p95 latency, error rate, CPU/memory), and renders interactive graphs for humans.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** (`http_requests_total`, `http_request_duration_seconds_bucket`, `up`, container/node CPU & memory) continuously emit quantitative telemetry from services and infrastructure.
   - **Alerts** (`HighRequestLatency`, `BackendServiceDown`, `HighHttp5xxErrorRate`) evaluate thresholds over those metrics continuously and transition from `inactive` -> `pending` -> `firing` to notify engineers immediately when SLOs are breached.
   - **Dashboards** correlate latency percentiles, request rates, 4xx/5xx error spikes, and resource saturation on a shared timeline, enabling rapid root-cause diagnosis during an incident.
