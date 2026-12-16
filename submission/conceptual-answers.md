# Written Conceptual Answers (Labs 1–6)

## Lab 1

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
A user-defined bridge network provides **automatic built-in DNS service discovery**, allowing containers like `frontend` to resolve `backend`, `postgres`, and `redis` by service name rather than fragile IP addresses. In contrast, Docker's default `bridge` network only supports communication by IP address (unless using deprecated `--link`). User-defined bridges also provide **network isolation** (only attached containers can communicate with each other), independent network lifecycle management, and configurable subnets/aliases.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
Nginx listens on port `80` as the single external entry point. It serves the compiled React SPA static files directly from `/usr/share/nginx/html` for `/`, and intercepts `/api/` and `/health` requests, forwarding them over the internal Docker bridge network to `http://backend:3000` so the backend, PostgreSQL, and Redis never need public host ports.

Forwarding client metadata headers preserves the true request context lost during proxying:
- `Host $host`: preserves the original hostname/port requested by the client.
- `X-Real-IP $remote_addr`: passes the client's actual IP address rather than Nginx's container IP.
- `X-Forwarded-For $proxy_add_x_forwarded_for`: appends the client IP to the proxy chain for auditing, logging, and rate limiting.
- `X-Forwarded-Proto $scheme`: informs the backend whether the original client connection used HTTP or HTTPS.

---

## Lab 2

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build and version-tag locally**: Build the image from its `Dockerfile` and tag it with an explicit registry prefix and semantic version (e.g., `localhost:5001/ssed-frontend:1.0.0`, avoiding `:latest`).
2. **Push to a reachable container registry**: Run `docker push` to upload image layers and OCI manifests to the registry.
3. **Provision and harden the VM**: Launch the Ubuntu VM, install Docker Engine, configure `ufw` to allow only required inbound ports (SSH `22/tcp` and HTTP `80/tcp`), and configure `/etc/docker/daemon.json` (`insecure-registries`) if using an HTTP local registry.
4. **Pull and run in detached mode**: On the VM, create an internal Docker bridge network, pull the versioned images (`docker pull`), supply runtime environment configuration (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), and run the containers (`docker run -d`) publishing only port `80` externally.
5. **Verify externally**: Confirm HTTP/API health from the host (`http://<VM_IP>`) and verify restricted backend/DB ports remain closed.

---

## Lab 3

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
Terraform uses **declarative HCL configuration**, where you describe the *desired end state* of infrastructure (networks, containers, volumes, outputs) rather than writing imperative step-by-step scripts. Terraform computes the dependency graph and execution diff automatically.
- **Providers** (e.g., `kreuzwerker/docker`, `hashicorp/random`) are plugins that translate Terraform resource blocks into API calls against the target platform (Docker Engine, cloud APIs, etc.) and report current resource attributes back to Terraform.
- **The State File (`terraform.tfstate`)** maps HCL resource definitions to real-world provisioned object IDs and metadata. It enables drift detection, dependency ordering, targeted updates, idempotent plans, and clean teardown.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
- **`terraform init`**: Initializes the working directory, configures the state backend, and downloads/verifies the required provider plugins (`.terraform/` and `.terraform.lock.hcl`).
- **`terraform plan`**: Refreshes state against real infrastructure, compares desired HCL with current state, and outputs a dry-run execution plan showing resources to create (`+`), update (`~`), replace (`-/+`), or destroy (`-`) without mutating anything.
- **`terraform apply`**: Executes the approved plan against provider APIs in dependency order, creates/updates resources, and writes the updated resource mappings to `terraform.tfstate`.
- **`terraform destroy`**: Reads `terraform.tfstate` and deletes all Terraform-managed resources in reverse dependency order, leaving an empty state (`0` managed resources).

---

## Lab 4

### Explain the exact purpose of the following fields in your manifests:
- **`apiVersion`**: Specifies the Kubernetes API group and version for the object schema (e.g., `apps/v1` for Deployment, `v1` for Service/ConfigMap).
- **`kind`**: Declares the Kubernetes resource type being defined (`Deployment`, `Service`, `ConfigMap`).
- **`metadata`**: Holds identifying information for the resource, such as `name`, `namespace`, and `labels`.
- **`spec`**: Defines the desired state and behavior of the resource (replicas, Pod template, ports, selectors).
- **`replicas`**: Sets the desired number of identical Pod instances maintained by a Deployment's ReplicaSet (e.g., `3` for high availability).
- **`selector`**: Defines label-matching rules (`matchLabels` in Deployment; key-value `selector` in Service) determining which Pods a Deployment manages or a Service routes traffic to.
- **`template`**: The Pod specification blueprint (`metadata.labels` + `spec.containers`) used by the ReplicaSet controller whenever creating or replacing Pods.
- **Service `type`**: Controls how the Service is exposed—`ClusterIP` for internal cluster-only DNS access (`ssed-backend-svc`), `NodePort` for exposing a static port on every cluster node (`ssed-frontend-svc`), or `LoadBalancer` for cloud external load balancers.
- **`port`**: The port number exposed *by the Service* that clients or other Pods connect to.
- **`targetPort`**: The actual port number *inside the backend Pod container* (`containerPort`) to which the Service forwards incoming traffic.

---

## Lab 5

### Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
Helm renders parameterized Go templates (`templates/*.yaml`) using `values.yaml` and CLI overrides (`--set`), submits the resulting Kubernetes manifests to the API server, and stores each deployment snapshot as a versioned **release secret** in the release namespace:
- **`install`**: Creates the Kubernetes resources and records the initial release as **Revision 1** (`status: deployed`).
- **`upgrade`**: Diffs the newly rendered manifests against the previous release, updates changed Kubernetes objects in place, marks the old revision `superseded`, and records **Revision 2**.
- **`rollback`**: Restores the manifest snapshot from a specified historical revision (e.g., Revision 1). Importantly, **Helm never overwrites or reuses Revision 1**; instead, it creates a **new monotonic Revision 3** (`Rollback to 1`), preserving a complete immutable audit trail of every state transition.
- **`uninstall`**: Deletes all Kubernetes resources tracked by the release and cleans up the release history so zero orphaned Deployments, Pods, or Services remain.

---

## Lab 6

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
- **Prometheus** is a **metrics collection, time-series storage (TSDB), and alerting engine**. Its primary responsibility is pulling (`/metrics`) telemetry on a scrape interval, storing labeled time-series data, evaluating PromQL queries, and triggering alerting rules when thresholds are breached.
- **Grafana** is a **visualization and observability dashboard platform**. Its primary responsibility is querying data sources like Prometheus via PromQL and rendering interactive graphs, gauges, and operational dashboards for human analysis and incident triage.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
1. **Metrics (Detection Telemetry)**: Exporters (`node-exporter`, `cadvisor`) and application endpoints (`/metrics` exposing `http_requests_total` and `http_request_duration_seconds_bucket`) continuously emit quantitative measurements of traffic, latency histograms, error counts, and resource usage.
2. **Alerts (Automated Notification)**: Prometheus continuously evaluates alerting rules against those metrics (e.g., `up == 0` or `histogram_quantile(0.95, ...) > 0.05` over a `for` duration). When breached, alerts transition from `inactive` → `pending` → `firing` to notify engineers immediately without manual watching.
3. **Dashboards (Root-Cause Diagnosis)**: Once alerted, engineers inspect correlated Grafana panels—comparing Request Throughput, p95 Latency, 4xx/5xx Error Rate, and CPU/Memory Utilization on a shared timeline—to pinpoint whether the issue is a traffic spike, slow database/downstream dependency, container OOM/CPU throttling, or application crash.
