# Written Conceptual Answers (AI316B – Labs 1–6)

---

## Lab 1: Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx)

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
- **Automatic DNS service discovery:** Containers on a user-defined bridge network can resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) via Docker's embedded DNS server, whereas the default `bridge` network only supports communication by IP address (unless legacy `--link` is used).
- **Network isolation:** Only containers explicitly attached to the user-defined bridge can communicate with one another, isolating internal services (`backend`, `postgres`, `redis`) from unrelated containers on the host.
- **Dynamic attachment and configurability:** Containers can be connected/disconnected on the fly without restarting, and custom subnets, gateways, and drivers can be configured per network.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
- **Reverse proxy role:** Nginx listens on host/container port `80` as the single external entry point. Static React assets are served directly from `/usr/share/nginx/html`, while requests to `/api/` and `/health` are proxied internally over `app-net` to `http://backend:3000`. The backend, PostgreSQL, and Redis never expose host ports.
- **Purpose of forwarding headers:**
  - `Host $host`: Preserves the original `Host` header requested by the client so the backend knows the external domain/port.
  - `X-Real-IP $remote_addr`: Passes the actual client IP address instead of Nginx's internal bridge IP.
  - `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing, rate-limiting, and logging.
  - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client connection used `http` or `https`.

---

## Lab 2: Container Image Publishing & VM Deployment

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build and tag with semantic versioning:** Build the image locally and tag it with an explicit registry and SemVer tag (e.g., `localhost:5000/ssed-frontend:1.0.0`, avoiding `:latest`).
2. **Push to a container registry:** Authenticate if required and push the tagged image (`docker push`) to a reachable OCI registry (local `registry:2` or Docker Hub).
3. **Prepare the VM & firewall:** Provision the Ubuntu VM with Docker installed, configure `ufw` to allow only `OpenSSH` and `80/tcp`, and (if using an HTTP local registry) add the host registry address to `/etc/docker/daemon.json` under `insecure-registries`.
4. **Pull and run on the VM:** Create an isolated bridge network, pull the versioned images (`docker pull`), and start PostgreSQL, Redis, backend (internal only, no `-p`), and frontend (`-p 80:80`) with the required environment variables.
5. **Verify:** Confirm containers are `Up` via `docker ps`, test `http://<VM_IP>` from the host, and verify restricted ports (`3000`, `5432`, `6379`) are unreachable externally.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
- **Declarative provisioning:** You declare *what* the desired end-state of your infrastructure looks like in HCL (`.tf` files) rather than writing imperative scripts describing *how* to create or update each resource. Terraform computes the dependency graph and determines the actions needed to reach that state.
- **Role of providers:** Providers (e.g., `kreuzwerker/docker`) are plugins that translate Terraform's resource schemas and lifecycle operations (CRUD) into API calls against a specific platform (Docker Engine, AWS, VirtualBox, etc.).
- **Role of the state file (`terraform.tfstate`):** Maps HCL resource blocks to real-world resource IDs, caches resource attributes/metadata, tracks dependencies, and enables drift detection during `plan` and clean teardown during `destroy`. Because state can contain sensitive values, it must never be committed to Git.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
- **`terraform init`:** Initializes the working directory, configures the backend, and downloads/locks the required provider plugins (`.terraform/` and `.terraform.lock.hcl`).
- **`terraform plan`:** Refreshes state against real infrastructure, compares desired HCL configuration with current state, and outputs an execution plan showing additions (`+`), modifications (`~`), and replacements/destructions (`-/+`, `-`) without making changes.
- **`terraform apply`:** Executes the planned API calls in dependency order to create, update, or replace resources, and updates `terraform.tfstate` and outputs.
- **`terraform destroy`:** Computes a destruction plan in reverse dependency order and deletes all Terraform-managed resources, leaving an empty state.

---

## Lab 4: Container Orchestration with Kubernetes (Deployment & Service)

### Explain the exact purpose of the following fields in your manifests:
- **`apiVersion`:** Specifies the Kubernetes API group and version for the resource schema (e.g., `apps/v1` for Deployment, `v1` for Service).
- **`kind`:** Identifies the Kubernetes object type being defined (e.g., `Deployment`, `Service`).
- **`metadata`:** Holds identifying information for the object, such as `name`, `namespace`, and `labels`.
- **`spec`:** Defines the desired state of the resource (replicas, Pod template, Service ports, etc.).
- **`replicas`:** Sets the desired number of identical Pod instances maintained by the Deployment's ReplicaSet (e.g., `3` for high availability and self-healing).
- **`selector`:** Tells the Deployment (`matchLabels`) or Service which Pods it manages or routes traffic to based on matching labels.
- **`template`:** The Pod specification blueprint used by the Deployment to create new Pods (including Pod `metadata.labels` and `spec.containers`).
- **Service `type`:** Determines how the Service is exposed—`ClusterIP` for internal cluster-only communication (`ssed-backend-svc`) and `NodePort` (or `LoadBalancer`) for external access (`ssed-frontend-svc`).
- **`port`:** The port on which the Service itself listens for incoming requests.
- **`targetPort`:** The port on the target Pod container to which the Service forwards traffic.

---

## Lab 5: Application Release Management with Helm Charts

### Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
- **`helm install`:** Renders Go templates with `values.yaml` (and `--set` overrides), submits the resulting Kubernetes manifests to the API server, and records the release in the cluster as **Revision 1**.
- **`helm upgrade`:** Computes a diff between the previous release manifests and newly rendered templates (e.g., with `image.tag=2.0.0`), applies updates to the cluster (with `--atomic` rolling back automatically on failure), and creates **Revision 2**.
- **`helm rollback`:** Reverts the live Kubernetes resources to the manifests of a target earlier revision (e.g., Revision 1). Importantly, **rollback does not overwrite or delete history—it creates a new monotonic revision (Revision 3)** whose description records the rollback to Revision 1.
- **`helm uninstall`:** Deletes all Kubernetes resources tracked by that release (Deployments, Services, Pods) and removes the release record, leaving zero orphaned objects.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
- **Prometheus:** Responsible for **metrics collection, storage, querying, and alerting**. It periodically scrapes `/metrics` endpoints (pull model), stores time-series data in its TSDB, evaluates PromQL expressions, and fires alerts when rules in `alerts.yml` breach thresholds.
- **Grafana:** Responsible for **visualization and dashboarding**. It connects to Prometheus as a data source, executes PromQL queries, and renders interactive time-series panels and dashboards for operators.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
- **Metrics** (e.g., `http_requests_total`, `http_request_duration_seconds_bucket`, `up`, `node_cpu_seconds_total`) provide raw, real-time quantitative telemetry from the application and host/containers.
- **Alerts** continuously evaluate PromQL thresholds against those metrics (such as p95 latency > 0.5s or `up == 0` / 5xx rate spikes) to **detect and notify** operators automatically when an incident begins.
- **Dashboards** correlate throughput, latency histograms, error rates, and CPU/memory utilization side-by-side so engineers can **diagnose** root causes (e.g., whether a latency spike coincides with CPU saturation or a traffic surge).
