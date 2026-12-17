# TaskFlow (SSED-ESE-Mock) — Lab Written Conceptual Answers

---

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
* **Automatic DNS service discovery:** Containers on a user-defined bridge network can resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) via Docker's embedded DNS server (`127.0.0.11`). The default `bridge` network does not provide automatic name resolution (only legacy `--link` or hardcoded IPs).
* **Network isolation:** Only containers explicitly attached to the user-defined bridge network can communicate with each other, isolating application traffic (database, Redis, backend) from unrelated containers on the host.
* **Dynamic attach/detach & custom configuration:** Containers can be connected/disconnected at runtime without recreating them, and the network supports custom subnets, gateways, and driver options.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
* **Role as a reverse proxy:** Nginx sits at the single public entry point (`port 80`), serves the compiled React SPA static bundle (`/`), and intercepts `/api/` and `/health` requests, forwarding them internally over the Docker bridge network to `http://backend:3000`. Clients never talk directly to the Express API, PostgreSQL, or Redis containers.
* **Purpose of forwarded client headers:**
  * `Host $host`: Preserves the original `Host` header requested by the client so the backend knows the domain/port for virtual hosting, links, and CORS/redirect logic.
  * `X-Real-IP $remote_addr`: Passes the actual client IP address instead of Nginx's internal container IP.
  * `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing, rate limiting, and security logs.
  * `X-Forwarded-Proto $scheme`: Tells the backend whether the original client request used `http` or `https` (critical when TLS is terminated at the proxy).

---

## Lab 2: Container Image Publishing & VM Deployment

### End-to-end steps to move a locally built container image to a running state on a remote VM instance
1. **Build & version-tag locally:** Build the application images with explicit semantic version tags (avoiding `:latest`), e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`.
2. **Push to a reachable registry:** Start/authenticate with a container registry (`registry:2` on `:5000` or Docker Hub) and push both tagged images (`docker push`).
3. **Prepare the VM host & firewall:** Provision the Ubuntu VM, install Docker, configure `insecure-registries` if pulling from an HTTP local registry, and enforce `ufw` firewall rules allowing only `OpenSSH` and `80/tcp`.
4. **Pull images on the VM:** Run `docker pull` from the VM against the registry so the versioned artifacts are downloaded to the VM's local Docker store.
5. **Run isolated containers on the VM:** Create a user-defined Docker bridge network, start `postgres`, `redis`, `backend` (no published ports), and `frontend` (publishing only `-p 80:80`) with environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), then verify via `docker ps` and `http://<VM_IP>`.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. How Terraform supports declarative infrastructure provisioning, and the roles of providers and the state file
* **Declarative model:** In HCL, you declare the desired end-state of resources (networks, volumes, containers, outputs) rather than imperative step-by-step commands. Terraform builds a dependency graph and calculates the exact diff needed to reach that state.
* **Providers:** Plugins (such as `kreuzwerker/docker`) that translate HCL resource blocks into concrete API calls against a target platform (Docker daemon, cloud APIs, libvirt, etc.).
* **State file (`terraform.tfstate`):** Maps HCL resource definitions to real-world provisioned resource IDs and metadata, enabling Terraform to detect configuration drift, compute incremental diffs, and cleanly destroy resources without guessing.

### 2. What happens during the four core Terraform lifecycle stages
* **`terraform init`:** Initializes the working directory, downloads the required provider plugins (e.g., `kreuzwerker/docker`), and sets up the state backend.
* **`terraform plan`:** Reads the `.tf` config and current state, refreshes real infrastructure state, and outputs a dry-run execution plan showing what will be created, updated, or destroyed without making changes.
* **`terraform apply`:** Executes the approved plan against the provider APIs in dependency order and writes the updated resource metadata to `terraform.tfstate`.
* **`terraform destroy`:** Computes a reverse-dependency plan and deletes all resources tracked in `terraform.tfstate`, leaving zero orphaned infrastructure.

---

## Lab 4: Container Orchestration with Kubernetes

### Exact purpose of each manifest field
* **`apiVersion`:** Specifies the Kubernetes API group and version schema used to parse the object (e.g., `apps/v1` for Deployments, `v1` for Services).
* **`kind`:** Identifies the Kubernetes resource type being declared (e.g., `Deployment`, `Service`, `ConfigMap`, `Secret`).
* **`metadata`:** Holds identifying attributes such as `name`, `namespace`, and `labels` used for discovery and grouping.
* **`spec`:** Defines the desired state for the resource (how many replicas, which container images, which ports to expose).
* **`replicas`:** Sets the desired number of identical Pod instances the Deployment's ReplicaSet must keep running and healthy (e.g., `3`).
* **`selector`:** Tells the Deployment (`matchLabels`) or Service which Pods it owns/routes to based on matching Pod labels.
* **`template`:** Blueprint used by the Deployment to create new Pods, containing Pod `metadata.labels` and `spec.containers`.
* **Service `type`:** Controls how the Service is exposed (`ClusterIP` for internal cluster-only traffic like `ssed-backend-svc`; `NodePort` or `LoadBalancer` for external access like `ssed-frontend-svc`).
* **`port`:** The port exposed by the Service itself that clients connect to (e.g., `80` on `ssed-frontend-svc`, `3000` on `ssed-backend-svc`).
* **`targetPort`:** The port inside the backend Pod's container to which the Service forwards incoming traffic (e.g., `80` for Nginx, `3000` for Express).

---

## Lab 5: Application Release Management with Helm Charts

### How Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall`, and revision numbering on rollback
* **`helm install`:** Renders Go templates with `values.yaml` (and `--set` overrides), submits the manifests to Kubernetes, and stores the release metadata as **Revision 1** inside a cluster Secret.
* **`helm upgrade`:** Computes a diff against the active revision, applies updated manifests (e.g., image tag `2.0.0`), and records a new **Revision 2** (with `--atomic`, automatically rolling back if Pods fail readiness).
* **`helm rollback <release> <rev>`:** Restores the manifests and values from the specified prior revision (e.g., Revision 1 with tag `1.0.0`). Importantly, Helm never overwrites history: a rollback creates a **new monotonic revision (Revision 3)** with a rollback audit description rather than reverting the counter back to 1.
* **`helm uninstall`:** Deletes all Kubernetes objects tracked by that release (Deployments, Services, ConfigMaps) and removes the release history from the namespace, leaving zero orphans.

---

## Lab 6: Observability, Alerting & Dashboards

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture
* **Prometheus:** A time-series metrics collection, storage (TSDB), and alerting engine. It periodically **scrapes** `/metrics` endpoints (`backend:3000`, `node-exporter`, `cadvisor`), evaluates PromQL queries, and evaluates alert rules in `alerts.yml` to transition alerts from `inactive` → `pending` → `firing`.
* **Grafana:** A visualization and dashboarding layer. It connects to Prometheus as a datasource, executes PromQL queries via API, and renders interactive time-series charts, gauges, and incident timelines for engineers.

### 2. How metrics, alerts, and dashboards work together to detect, notify, and diagnose issues
* **Metrics** continuously capture raw system and application telemetry (e.g., `http_requests_total`, `http_request_duration_seconds_bucket`, `container_cpu_usage_seconds_total`, `up`) as structured time series.
* **Alerts** automatically evaluate PromQL thresholds over those metrics (`p95 > 0.5s`, `up == 0`, or `5xx rate > 0.05/s`) so on-call engineers are notified immediately when SLOs degrade instead of manually watching screens.
* **Dashboards** correlate throughput, latency percentiles, error rates, and CPU/memory utilization side-by-side on a unified timeline so responders can quickly diagnose *why* an alert fired (e.g., distinguishing a backend crash from a traffic spike or CPU saturation).
