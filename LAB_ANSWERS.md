# Written Conceptual Answers — AI316B End-to-End DevOps Labs (TaskFlow)

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
- **Automatic DNS Service Discovery:** Containers on a user-defined bridge network resolve one another by service/container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) via Docker's embedded DNS server (`127.0.0.11`). The default `bridge` network does not provide automatic name-based DNS resolution (requiring deprecated `--link` flags or fragile hardcoded IP addresses).
- **Network Isolation:** Only containers explicitly attached to the user-defined bridge network can communicate directly, isolating the application stack (`frontend`, `backend`, `postgres`, `redis`) from unrelated containers on the host.
- **Dynamic Attachment & Configurability:** Containers can be attached/detached dynamically at runtime without restarting, and custom subnets, gateways, and MTU settings can be configured per network.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
- **Reverse Proxy Role:** Nginx listens on the public entry point (`port 80`), serves the compiled React SPA static files (`/usr/share/nginx/html`) directly for `/`, and intercepts `/api/` and `/health` requests, forwarding them internally over the Docker bridge network to `http://backend:3000`. This hides internal service topology, keeps `backend` (`3000`), `postgres` (`5432`), and `redis` (`6379`) unpublished from the host, and provides a single unified origin (avoiding CORS issues).
- **Purpose of Forwarding Client Headers:** Without forwarded headers, the backend sees all connections as originating from the Nginx proxy's internal IP and host:
  - `Host $host`: Preserves the original `Host` header requested by the client (needed for virtual hosting, link generation, and cookie/CORS checks).
  - `X-Real-IP $remote_addr`: Passes the client's actual IP address for logging, auditing, and rate-limiting.
  - `X-Forwarded-For $proxy_add_x_forwarded_for`: Maintains the full chain of client and proxy IP addresses across hops.
  - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client request arrived over `http` or `https` (critical for secure cookies and redirect URLs).

---

## Lab 2: Container Image Publishing & VM Deployment

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build & Tag with Semantic Versioning:** Build the images locally from `Dockerfile`s using an explicit registry prefix and SemVer tag (e.g., `localhost:5000/ssed-frontend:1.0.0`, `localhost:5000/ssed-backend:1.0.0`, avoiding mutable `:latest` tags).
2. **Start / Prepare Registry & Configure Insecure Registry (if local HTTP):** Ensure `registry:2` is running on port `5000` and both host and VM Docker daemons trust the registry address in `daemon.json` (`insecure-registries`).
3. **Push Images to Registry:** Push the tagged images (`docker push localhost:5000/ssed-frontend:1.0.0` and `ssed-backend:1.0.0`) so artifacts are stored centrally in the OCI registry.
4. **Provision & Harden the VM:** Launch the Ubuntu VM (Multipass/VirtualBox), install Docker Engine/Compose, and configure `ufw` to allow only SSH (`OpenSSH`) and web traffic (`80/tcp`).
5. **Pull & Run on the VM:** Transfer the Compose/env configuration (including `DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`, and `init.sql`), pull the tagged images from `<HOST_IP>:5000` (or registry), and run `docker compose up -d` publishing **only** port `80` (keeping `3000`, `5432`, and `6379` internal because Docker-published ports bypass `ufw`).
6. **Verify:** Confirm `docker ps` shows running containers, test `http://<VM_IP>`, and verify restricted ports are unreachable externally.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
- **Declarative Provisioning:** In HCL (`.tf` files), you declare the **desired end state** (what networks, containers, and outputs should exist) rather than writing imperative step-by-step creation/update scripts. Terraform builds a dependency graph (DAG), compares desired config against current state, and computes the minimal ordered actions to converge.
- **Providers:** Plugins (e.g., `kreuzwerker/docker`, `terra-farm/virtualbox`) that translate Terraform's generic HCL resource lifecycle (`Create`, `Read`, `Update`, `Delete`) into concrete API calls against the target platform (Docker Engine daemon, cloud APIs, hypervisors).
- **State File (`terraform.tfstate`):** Maps declared HCL resource blocks to real-world resource IDs and metadata, tracks dependencies, enables drift detection and idempotent plans (`plan` exit code `0` when no changes exist), and must be excluded from Git (via `.gitignore`) because it can contain sensitive attributes.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
- **`terraform init`:** Initializes the working directory, downloads/installs required provider plugins and modules into `.terraform/`, sets up the state backend, and writes `.terraform.lock.hcl`.
- **`terraform plan`:** Refreshes state against real infrastructure, diffs HCL configuration vs. state, and produces a dry-run execution plan showing exact additions (`+`), modifications (`~`), and destructions (`-`) without mutating resources (`-detailed-exitcode` returns `0` for no diff, `2` for changes).
- **`terraform apply`:** Executes the approved plan against provider APIs in dependency order, creates/updates/replaces resources, updates `terraform.tfstate`, and prints defined `output` values.
- **`terraform destroy`:** Computes a reverse-dependency teardown plan, deletes all Terraform-managed infrastructure resources cleanly, and empties the state tracking for those resources.

---

## Lab 4: Container Orchestration with Kubernetes (Deployment & Service)

### Explain the exact purpose of the following fields in your manifests:
- **`apiVersion`:** Specifies the Kubernetes API group and version schema for the object (e.g., `apps/v1` for `Deployment`, `v1` for `Service`/`ConfigMap`/`Secret`).
- **`kind`:** Identifies the Kubernetes resource type being declared (e.g., `Deployment`, `Service`).
- **`metadata`:** Holds identifying metadata such as `name`, `namespace`, `labels`, and `annotations` used for discovery, selection, and organization.
- **`spec`:** Defines the **desired state** of the resource (replicas, Pod template, ports, selectors, etc.) that Kubernetes controllers continuously reconcile.
- **`replicas`:** Sets the desired number of identical Pod instances maintained by the Deployment's ReplicaSet (e.g., `3` for high availability and self-healing).
- **`selector`:** Tells the Deployment (`spec.selector.matchLabels`) or Service (`spec.selector`) which Pods (matching specific key-value `labels`) it owns or routes traffic to.
- **`template`:** The Pod blueprint (`spec.template`) containing Pod metadata (`labels`) and `spec.containers` (image, `imagePullPolicy`, `containerPort`, probes, env) used to stamp out new Pods.
- **Service `type`:** Determines how the Service is exposed:
  - `ClusterIP`: Internal cluster-only virtual IP (used for `ssed-backend-svc` / `postgres` / `redis`).
  - `NodePort`: Exposes the Service on a static port (`30000–32767`, e.g. `30080`) on every cluster node's IP for external access.
  - `LoadBalancer`: Provisions an external load balancer (cloud or tunnel) backed by NodePort/ClusterIP.
- **Service `port`:** The port number on which the Kubernetes Service itself listens for incoming requests (e.g., `80`).
- **Service `targetPort`:** The port on the backing Pod's container (`containerPort`) to which the Service forwards traffic (e.g., `80` on `ssed-frontend` or `3000` on `ssed-backend`).

---

## Lab 5: Application Release Management with Helm Charts

### Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
- **`helm install`:** Renders Go templates (`templates/*.yaml`) using `values.yaml` and `--set` overrides, submits the resulting Kubernetes manifests to the API server, and stores the release metadata/snapshot as **Revision 1** (in a Kubernetes Secret in the release namespace).
- **`helm upgrade`:** Renders updated templates/values (e.g., bumping `image.tag` from `1.0.0` to `2.0.0`), computes a 3-way merge diff against the live cluster and previous release, updates Kubernetes resources via rolling update (`--atomic` auto-rolls back on failure), and creates **Revision 2**.
- **`helm rollback`:** Restores the manifests/configuration of a specified earlier revision (e.g., `helm rollback ssed-release 1`).
  - **Revision Numbering on Rollback:** Helm revisions are strictly **monotonic and append-only**. Rolling back to Revision 1 does **not** overwrite or revert the counter back to 1; instead, it creates a brand-new **Revision 3** whose configuration matches Revision 1, preserving full audit history in `helm history`.
- **`helm uninstall`:** Deletes all Kubernetes resources tracked by the release (Deployments, Services, etc.) and purges the release history records from the namespace, leaving zero orphaned objects.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
- **Prometheus (Collection, Storage & Alert Evaluation):** A time-series metrics database and pull-based scraper. Its primary responsibilities are periodically scraping `/metrics` HTTP endpoints (`backend:3000/metrics`, `node-exporter:9100`, `cadvisor:8080`), storing labeled time-series samples in its TSDB, evaluating PromQL queries, and evaluating alerting rules (`alerts.yml`) to transition alerts between `inactive`, `pending`, and `firing`.
- **Grafana (Visualization & Dashboards):** A visualization and observability UI layer. Its primary responsibility is connecting to data sources (such as Prometheus), executing PromQL queries to render interactive time-series dashboards (throughput, p95 latency, error rates, CPU/memory), and enabling operators to inspect trends and correlate incidents visually.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
- **Metrics (Detection Signal):** Applications and infrastructure emit quantitative telemetry (`http_requests_total` counters by route/status, `http_request_duration_seconds` histograms, and `node_cpu`/`container_memory` gauges) scraped continuously by Prometheus.
- **Alerts (Automated Notification):** Alerting rules continuously evaluate PromQL thresholds (e.g., `histogram_quantile(0.95, ...)` > `0.25s`, `up == 0`, or 5xx error rate > `0`) so teams are notified immediately (`pending` -> `firing`) without staring at screens 24/7.
- **Dashboards (Diagnosis & Root-Cause Analysis):** Once an alert fires, engineers open Grafana dashboards to correlate the incident timeline—comparing throughput spikes against p95 latency surges, isolating which route or HTTP status (`4xx`/`5xx`) failed, and checking whether host CPU saturation or container memory exhaustion caused the degradation.
