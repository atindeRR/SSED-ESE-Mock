# AI316B – Written Conceptual Answers (Labs 1–6)

**Application:** TaskFlow (React + Express + PostgreSQL + Redis)

---

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
1. **Automatic Service Discovery (DNS Resolution):** Containers attached to a user-defined bridge network (`app-net` / `taskflow-app-net`) can resolve one another by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) via Docker's embedded DNS server. The legacy default `bridge` network does not provide automatic name resolution—only IP-based communication or deprecated `--link` flags.
2. **Network Isolation & Security:** A user-defined bridge creates an isolated broadcast domain. Only containers explicitly attached to that network can communicate with each other, whereas any container started without `--network` lands on the default `bridge` and can potentially reach other unrelated containers there.
3. **Dynamic Attachment & Configurability:** Containers can be connected to or disconnected from user-defined bridges on the fly without restarting, and custom subnets, gateways, and MTU settings can be configured per network.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
* **Role as Reverse Proxy:** Nginx is the single public entry point exposed on host port `80`. Clients send all HTTP requests to Nginx rather than directly to the Express API or internal services (`backend`, `postgres`, `redis`), which remain unexposed on the internal Docker bridge network. Nginx serves static React assets for `/` (`try_files $uri $uri/ /index.html`) and forwards `/api/` and `/health` requests upstream to `http://backend:3000` using `proxy_pass`. This hides internal topology, enables load balancing/TLS termination/caching, and reduces the attack surface.
* **Purpose of Forwarding Client Headers:** When Nginx proxies a request to `backend:3000`, the TCP connection to Express originates from the Nginx container's IP rather than the end user's browser. Without forwarding headers, the backend only sees Nginx's internal IP and hostname:
  * `Host $host`: Preserves the original `Host` header requested by the client so virtual hosts, redirects, and URL generation match the public address.
  * `X-Real-IP $remote_addr`: Passes the immediate client's IP address for logging, auditing, and per-IP rate limiting.
  * `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain list so multi-hop proxies preserve the full client-to-server path.
  * `X-Forwarded-Proto $scheme`: Tells the backend whether the client originally connected over `http` or `https`, preventing mixed-content or redirect loops when TLS is terminated at the proxy.

---

## Lab 2: Container Image Publishing & VM Deployment

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build & Semantic Tagging:** Build the application Docker images locally (`docker build`) and tag them with a registry address and an immutable semantic version tag (avoiding `:latest`), e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`.
2. **Push to Container Registry:** Authenticate if using a private cloud registry (or configure `insecure-registries` for a local `registry:2`) and run `docker push` to upload the image layers and OCI manifest to the registry.
3. **Prepare the Target VM & Firewall:** Provision the Linux VM with Docker installed, configure `insecure-registries` if pulling from an HTTP local registry (`<HOST_IP>:5000`), and lock down the host firewall (`ufw`) to allow only SSH (`22`) and HTTP (`80`), keeping backend (`3000`), PostgreSQL (`5432`), and Redis (`6379`) unpublished so they cannot bypass `ufw`.
4. **Pull & Run on the VM:** SSH into the VM, create an isolated Docker bridge network, pull the versioned images from the registry (`docker pull`), start `postgres` and `redis` with internal networking, and run the `backend` (with `DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`) and `frontend` (publishing `-p 80:80`) containers in detached mode (`-d`).
5. **Verify:** Confirm containers are `Up` (`docker ps`), verify `http://<VM_IP>` responds with HTTP 200 from the host, and confirm restricted internal ports remain unreachable from outside the VM.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
* **Declarative Provisioning:** In HCL (`.tf` files), you declare *what* the desired end state of the infrastructure should be (networks, containers, ports, labels) rather than writing imperative step-by-step scripts. Terraform builds a dependency graph, compares the declared configuration against the current state, and computes the minimal set of creates, updates, or replacements needed to converge on that target state idempotently.
* **Role of Providers:** Providers (such as `kreuzwerker/docker`, `terra-farm/virtualbox`, or cloud providers) are plugins that translate Terraform's generic resource CRUD lifecycle into concrete API calls against the target platform (e.g., Docker Engine socket/named pipe).
* **Role of the State File (`terraform.tfstate`):** The state file maps HCL resource blocks to real-world object IDs, attributes, and metadata. Terraform uses it to detect configuration drift, determine resource dependencies/ordering, and calculate incremental diffs during `plan` and `apply`. Because state can hold sensitive attributes, `.terraform/` and `*.tfstate` are excluded via `.gitignore`.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
1. **`terraform init`:** Initializes the working directory, downloads the required provider plugins specified in `required_providers`, initializes the backend (local or remote state storage), and generates `.terraform.lock.hcl`.
2. **`terraform plan`:** Reads `.tf` files, refreshes/reads current state, compares desired vs. actual state, and produces a dry-run execution plan showing every resource to be created (`+`), modified in place (`~`), replaced (`-/+`), or destroyed (`-`) without mutating infrastructure. (With `-detailed-exitcode`, exit code `0` confirms zero drift / idempotency.)
3. **`terraform apply`:** Executes the actions from the execution plan in dependency order via the provider APIs, provisions or updates the real resources, and writes the updated resource IDs and attributes into `terraform.tfstate`.
4. **`terraform destroy`:** Computes the reverse dependency graph of all resources tracked in state and deletes them cleanly from the target environment, leaving zero orphaned resources in `terraform.tfstate`.

---

## Lab 4: Container Orchestration with Kubernetes

### Explain the exact purpose of the following fields in your manifests:
* **`apiVersion`:** Specifies the Kubernetes API group and version schema for the object (e.g., `apps/v1` for `Deployment`, `v1` for `Service` and `ConfigMap`).
* **`kind`:** Identifies the type of Kubernetes resource being declared (e.g., `Deployment`, `Service`, `ConfigMap`).
* **`metadata`:** Holds identifying attributes for the object, such as `name`, `namespace`, and `labels` used for grouping and selection.
* **`spec`:** Defines the desired state and behavioral configuration for that resource (container images, replica counts, ports, selectors).
* **`replicas`:** (Under `Deployment.spec`) Sets the desired number of identical Pod instances (e.g., `3` for `ssed-frontend`) that the ReplicaSet controller continuously reconciles; deleting one Pod triggers automatic recreation to maintain the count.
* **`selector`:** Defines label-matching rules (`matchLabels` on a Deployment, `selector` on a Service) that bind a controller or Service to the target set of Pods.
* **`template`:** (Under `Deployment.spec.template`) The Pod specification blueprint—including Pod `metadata.labels` and container definitions (`image`, `imagePullPolicy`, `ports`, probes)—used whenever the ReplicaSet creates new Pods.
* **Service `type`:** Determines how the Service is exposed: `ClusterIP` (default internal-only virtual IP inside the cluster, used for `ssed-backend-svc`) vs. `NodePort` (exposes the Service on a static port across cluster nodes, used for `ssed-frontend-svc` on `30080`) or `LoadBalancer`.
* **Service `port`:** The port number on which the Kubernetes Service itself listens for incoming requests (e.g., `80` for `ssed-frontend-svc`, `3000` for `ssed-backend-svc`).
* **Service `targetPort`:** The port on the backing Pod container to which traffic arriving at the Service `port` is forwarded (matching `containerPort`, e.g., `80` on `frontend` or `3000` on `backend`).

---

## Lab 5: Application Release Management with Helm Charts

### Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
Helm packages parameterized Kubernetes templates (`templates/*.yaml`) with default configuration (`values.yaml`) and metadata (`Chart.yaml`) into a versioned unit, and tracks each deployment as a named **release** stored in Kubernetes Secrets inside the release namespace:
* **`helm install`:** Renders the Go templates using `values.yaml` and `--set` overrides, submits the resulting manifests to the Kubernetes API server, and records **Revision 1** (`status: deployed`).
* **`helm upgrade`:** Renders an updated set of manifests with new chart/value inputs (such as `image.tag=2.0.0`), computes and applies the diff to the cluster (with `--atomic` automatically reverting if readiness fails), and records **Revision 2** while marking Revision 1 as `superseded`.
* **`helm rollback`:** Re-applies the manifest snapshot from an earlier revision (e.g., Revision 1). Crucially, Helm uses **monotonic append-only revision numbering**: rolling back to Revision 1 does **not** overwrite or delete Revision 2 or revert the counter back to 1—instead, it creates a brand-new **Revision 3** whose active configuration matches Revision 1 (with a history description such as `Rollback to 1`), preserving a complete immutable audit trail.
* **`helm uninstall`:** Deletes all Kubernetes resources associated with the release (Deployments, Pods, Services) and removes the release history records cleanly so zero orphaned resources remain.

---

## Lab 6: Observability, Alerting & Dashboards

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
* **Prometheus (Metrics Collection, Storage & Alert Evaluation):** Prometheus is a pull-based time-series database (TSDB) and monitoring engine. Its primary responsibilities are periodically scraping `/metrics` HTTP endpoints from configured targets (`taskflow-backend`, `node-exporter`, `cadvisor`), storing labeled time-series samples locally, executing PromQL queries, and evaluating `alerts.yml` rules to transition alerts between `inactive`, `pending`, and `firing` states.
* **Grafana (Visualization & Dashboards):** Grafana is an observability UI and dashboarding layer. It does not scrape targets or store metrics itself; instead, it connects to Prometheus as a data source, executes PromQL queries on a refresh interval, and renders interactive time-series graphs, gauges, and alert status panels for engineers.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
1. **Detection (Metrics):** Instrumented endpoints (such as TaskFlow's `GET /metrics` exposing `http_requests_total` counters and `http_request_duration_seconds` histograms alongside host/container exporters) continuously capture latency distributions, request throughput, HTTP status codes, and CPU/memory usage as structured time-series data.
2. **Notification (Alerts):** Prometheus continuously evaluates alerting rules against incoming metrics—e.g., firing `HighRequestLatency` when the p95 `http_request_duration_seconds_bucket` exceeds `0.5s`, `HighHttpErrorRate` when 5xx rates spike, or `BackendServiceDown` when `up == 0`. This turns passive telemetry into proactive notifications before users report outages.
3. **Diagnosis (Dashboards):** When an alert fires, engineers inspect Grafana dashboards correlating throughput, p95 latency, 4xx/5xx error spikes, and container CPU/memory utilization on a shared timeline—pinpointing whether a slowdown stems from a traffic surge, a failing downstream dependency (PostgreSQL/Redis), CPU throttling, or memory pressure.
