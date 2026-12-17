# SSED-ESE-Mock Lab Written Answers & Verification Evidence

> This document provides complete answers to the conceptual written questions for Labs 1–6 in [README.md](README.md), tailored to the TaskFlow implementations in this repository.

---

## Lab 1: Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx)

### Q1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
1. **Automatic DNS Service Discovery:** On a user-defined bridge network (`taskflow-app-net` / `app-net`), Docker's embedded DNS server (`127.0.0.11`) automatically resolves container and Compose service names (`backend`, `postgres`, `redis`, `frontend`). On the legacy default `bridge` network, containers can only communicate by IP address unless deprecated `--link` flags are used.
2. **Network Isolation:** Only containers explicitly attached to the user-defined bridge network can communicate with one another. Internal services (`backend`, `postgres`, `redis`) stay isolated from unrelated containers running on the default bridge.
3. **Runtime Flexibility & Configurability:** User-defined networks support custom subnets/gateways, network aliases, and dynamic attachment/detachment of running containers without recreating them.

### Q2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
* **Reverse Proxy Role:** The `frontend` Nginx container is the sole service publishing host port `80`. It serves the compiled React/Vite static assets directly for `/`, and forwards `/api/` and `/health` requests over the internal `app-net` bridge network to `http://backend:3000`. Because `backend`, `postgres`, and `redis` publish zero host ports, clients never communicate with application or database internals directly.
* **Purpose of Forwarded Client Headers:**
  * `Host $host`: Preserves the original `Host` header sent by the client so the backend knows the public domain/port being accessed (important for URL generation and host validation).
  * `X-Real-IP $remote_addr`: Passes the actual client IP address instead of the Nginx container's internal Docker bridge IP.
  * `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client's IP to the proxy chain header so the backend has full provenance across multi-hop proxies for logging, auditing, and rate limiting.
  * `X-Forwarded-Proto $scheme`: Tells the backend whether the original client request arrived over `http` or `https`, enabling accurate redirect/cookie behavior behind TLS-terminating proxies.

---

## Lab 2: Container Image Publishing & VM Deployment (Local Registry & Local VM)

### Q. Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Build & Tag with Semantic Version:** Build the container images locally (`docker compose build` / `docker build`) and tag them with an explicit registry path and semantic version (`localhost:5000/ssed-frontend:1.0.0`, `localhost:5000/ssed-backend:1.0.0`), avoiding mutable `:latest` tags.
2. **Push to Container Registry:** Start or authenticate to the container registry (`registry:2` on `localhost:5000`) and push the tagged images (`docker push`) so immutable OCI manifests and layers are stored centrally.
3. **Provision & Harden the VM:** Launch the target Ubuntu VM (via VirtualBox/Vagrant), install Docker Engine, configure registry access (`/etc/docker/daemon.json` `insecure-registries` for local HTTP registries or `docker login` for cloud registries), and enable `ufw` allowing only `OpenSSH` and `80/tcp`.
4. **Pull & Run Detached with Port Isolation:** On the VM, pull the published images from the registry (`docker pull`), create an internal Docker bridge network, start `postgres`, `redis`, and `ssed-backend` without `-p` host port bindings (since Docker-published ports bypass `ufw`), and start `ssed-frontend` detached (`-d`) publishing only `-p 80:80`.
5. **Verify Endpoint, Firewall & Runtime:** Confirm HTTP access from the host (`http://<VM_IP>:80`), verify restricted ports (`3000, 3001, 5432, 6379`) refuse external connections, and audit running container tags via SSH (`docker ps`).

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### Q1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
* **Declarative Provisioning:** In HCL (`./terraform/*.tf`), you declare *what* the desired infrastructure end-state should look like (`docker_network`, `docker_image`, `docker_container`, `output`) rather than writing imperative shell steps. Terraform builds a dependency graph and determines the exact create/update/destroy actions needed to converge reality to the configuration.
* **Role of Providers:** Providers (such as `kreuzwerker/docker`) are plugins that translate Terraform's generic resource lifecycle operations (`Create`, `Read`, `Update`, `Delete`) into API calls against the underlying platform (Docker Engine, VirtualBox, AWS, etc.).
* **Role of the State File (`terraform.tfstate`):** The state file records the mapping between HCL resource blocks and real infrastructure IDs/attributes. Terraform uses it to detect drift, compute minimal execution plans, manage resource dependencies, and cleanly destroy all provisioned resources.

### Q2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
1. **`terraform init`:** Initializes the working directory, downloads/caches required provider binaries (`kreuzwerker/docker`) matching `required_providers` constraints, and sets up the state backend.
2. **`terraform plan`:** Refreshes current resource state from the provider API, compares live attributes against HCL definitions, and produces a dry-run execution plan showing planned creations, in-place updates, replacements, or deletions (returning exit code `0` with `-detailed-exitcode` when zero drift exists).
3. **`terraform apply`:** Executes the execution plan in topological dependency order against provider APIs, creating/modifying resources and persisting the updated resource metadata to `terraform.tfstate`.
4. **`terraform destroy`:** Plans and executes deletion of every resource tracked in `terraform.tfstate` in reverse dependency order, leaving zero managed resources behind.

---

## Lab 4: Container Orchestration with Kubernetes (Deployment & Service)

### Q. Explain the exact purpose of the following fields in your manifests:
* **`apiVersion`:** Specifies the Kubernetes API group and schema version for the resource (e.g., `apps/v1` for `Deployment`, `v1` for `Service` and `ConfigMap`).
* **`kind`:** Declares the Kubernetes resource type (`Deployment`, `Service`, `ConfigMap`).
* **`metadata`:** Holds resource identity and organizational fields including `name`, `labels`, and optional `namespace`.
* **`spec`:** Defines the desired state configuration of the resource (replica count and Pod template for a `Deployment`; exposure type, selector, and ports for a `Service`).
* **`replicas`:** Sets the desired number of identical Pod instances maintained continuously by the `Deployment`'s underlying `ReplicaSet` (e.g., `3` for `ssed-frontend`).
* **`selector`:** A label query (`spec.selector.matchLabels` in `Deployment`, `spec.selector` in `Service`) that associates a controller or `Service` with the matching set of Pods.
* **`template`:** The embedded Pod blueprint (`metadata.labels` and `spec.containers`) used by the `ReplicaSet` whenever new or replacement Pods must be scheduled.
* **Service `type`:** Controls how the `Service` is exposed—`ClusterIP` (internal cluster-only virtual IP, used by `ssed-backend-svc`) or `NodePort` / `LoadBalancer` (external access via node port `30080`, used by `ssed-frontend-svc`).
* **`port`:** The port number on which the `Service` itself listens for incoming traffic (e.g., `80` on `ssed-frontend-svc`, `3000` on `ssed-backend-svc`).
* **`targetPort`:** The port on the backing Pod container (`containerPort`) to which the `Service` forwards incoming traffic.

---

## Lab 5: Application Release Management with Helm Charts

### Q. Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.
* **`helm install`:** Renders Go templates inside `templates/` using `values.yaml` (and any `--set` overrides), submits the generated Kubernetes manifests to the API server, and records the release snapshot in a Kubernetes Secret as **Revision 1**.
* **`helm upgrade`:** Renders updated manifests (e.g., switching `image.tag` from `1.0.0` to `2.0.0`), computes a three-way strategic merge diff against the live cluster and prior release state, applies updates (`--atomic` automatically reverts if Pods fail readiness), and records **Revision 2**.
* **`helm rollback`:** Restores the cluster manifests to a specified prior revision (e.g., `helm rollback ssed-release 1`). **Revision numbering is strictly monotonic:** rolling back to Revision 1 does **not** overwrite Revision 1 or decrement the counter—instead, Helm creates a **new Revision 3** whose state matches Revision 1 and records `Rollback to 1` in `helm history`, preserving a complete audit log.
* **`helm uninstall`:** Removes all Kubernetes objects created by the release (`Deployment`, `ReplicaSet`, `Pods`, `Service`) along with its release history Secrets, leaving zero orphaned resources.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### Q1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.
* **Prometheus:** A pull-based **time-series metrics collection, storage, PromQL query, and alerting engine**. It periodically scrapes HTTP `/metrics` endpoints (`taskflow-backend`, `node-exporter`, `cadvisor`), stores samples in its Time-Series Database (TSDB), and evaluates alerting rules (`alerts.yml`) to transition alerts across `inactive`, `pending`, and `firing` states.
* **Grafana:** A **visualization, dashboarding, and analytics UI**. It queries Prometheus via PromQL over the configured Prometheus data source and renders real-time time-series panels (throughput, p95 latency, 5xx error rates, CPU/memory utilization) for operators.

### Q2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
1. **Metrics (Telemetry Foundation):** Instrumenting the backend (`http_requests_total` counter, `http_request_duration_seconds_bucket` histogram) alongside host/container exporters (`node-exporter`, `cadvisor`) captures continuous quantitative signals across traffic, latency, errors, and resource saturation.
2. **Alerts (Automated Detection & Notification):** Prometheus evaluates PromQL alert rules (`HighRequestLatency` on p95 duration, `TaskFlowBackendDown` on `up == 0`, `HighHttpErrorRate` on `5xx` responses) every `evaluation_interval` so regressions trigger notifications automatically without human polling.
3. **Dashboards (Rapid Root-Cause Diagnosis):** Once an alert fires, engineers inspect the 4-panel Grafana dashboard to correlate throughput spikes, p95 latency jumps, 5xx errors, and container CPU/memory usage side-by-side—distinguishing between traffic overload, memory/CPU exhaustion, or downstream database/cache failures.

---

## Automated Verification Scorecard (`verify.sh`)

Executed via WSL2 (`ssed-ubuntu`) from repository root:
```bash
./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v
```

* **Passed:** `38` | **Failed:** `0` | **Skipped:** `0`
* **Score:** `100 / 100 points (100%)`
* **Suite Breakdown:**
  * **Lab 1 (`TC1.1`–`TC1.9`):** `9/9 PASS` (`18/18 pts`)
  * **Lab 2 (`TC2.1`–`TC2.5`):** `5/5 PASS` (`12/12 pts`)
  * **Lab 3 (`TC3.1`–`TC3.6`):** `6/6 PASS` (`15/15 pts`)
  * **Lab 4 (`TC4.1`–`TC4.7`):** `7/7 PASS` (`20/20 pts`)
  * **Lab 5 (`TC5.1`–`TC5.6`):** `6/6 PASS` (`18/18 pts`)
  * **Lab 6 (`TC6.1`–`TC6.5`):** `5/5 PASS` (`17/17 pts`)

