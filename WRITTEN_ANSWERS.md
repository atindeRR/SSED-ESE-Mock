# Written Conceptual Answers — SSED End-Sem Exam

---

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
* **Automatic DNS service discovery:** On a user-defined bridge network, Docker's embedded DNS server resolves container and Compose service names (e.g., `backend`, `postgres`, `redis`) to their internal IPs. On the default `bridge` network, containers can only communicate by IP address (unless using deprecated `--link`).
* **Network isolation:** User-defined bridges isolate application tiers from unrelated containers running on the default bridge.
* **Dynamic attachment/detachment:** Containers can be connected to and disconnected from user-defined networks at runtime without recreating them.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
* **Reverse proxy role:** Nginx listens on host port `80` as the single external entry point. It serves static React build assets for `/`, proxies `/api/` and `/health` requests internally to `http://backend:3000` over the `app-net` bridge network, and keeps `backend`, `postgres`, and `redis` unexposed to the host.
* **Purpose of forwarding headers:**
  * `Host $host`: Preserves the original `Host` header requested by the client so the backend knows which domain/port was addressed.
  * `X-Real-IP $remote_addr`: Passes the client's actual IP address instead of the Nginx proxy's internal container IP.
  * `X-Forwarded-For $proxy_add_x_forwarded_for`: Maintains the full chain of client and proxy IP addresses for auditing, logging, and rate-limiting.
  * `X-Forwarded-Proto $scheme`: Tells the backend whether the original client connection used `http` or `https` (critical for redirects and secure cookies).

---

## Lab 2: Container Image Publishing & VM Deployment

### End-to-end steps to move a locally built container image to a running state on a remote VM instance
1. **Build & Tag with SemVer:** Build the application images locally and tag them with explicit semantic versions and registry prefix (e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`), avoiding `:latest`.
2. **Push to Registry:** Push the versioned images to the container registry (`docker push ...`).
3. **Provision & Harden VM:** Launch the Ubuntu VM, install Docker, and configure the firewall (`ufw allow OpenSSH`, `ufw allow 80/tcp`, `ufw enable`).
4. **Configure Registry Access on VM:** If using an insecure/local HTTP registry, add `<HOST_IP>:5000` to `/etc/docker/daemon.json` (`insecure-registries`) on the VM and restart Docker.
5. **Pull & Run Detached:** Pull the images onto the VM (`docker pull ...`), create an internal Docker bridge network, start `postgres` and `redis` without host port mappings, start `backend` with required environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`) without host port mappings, and start `frontend` publishing only port `80:80`.
6. **Verify:** Confirm `docker ps` shows all containers `Up` and test `http://<VM_IP>` from the host while verifying restricted ports (`3000`, `5432`, `6379`) remain unreachable.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
* **Declarative provisioning:** In HCL, you declare the *desired end state* of resources (what should exist), rather than writing imperative scripts (step-by-step commands). Terraform computes the dependency graph and execution plan to reach that state.
* **Providers:** Plugins (e.g., `kreuzwerker/docker`) that translate Terraform resource blocks into API calls against a target platform (Docker Engine, cloud APIs, VirtualBox, etc.).
* **State file (`terraform.tfstate`):** Maps declared HCL resources to real-world resource IDs and attributes. Terraform uses it to detect drift, compute minimal diffs during `plan`, and know what to update or destroy.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
* **`terraform init`:** Initializes the working directory, downloads/installs required provider plugins and modules, and configures the backend.
* **`terraform plan`:** Refreshes state against real infrastructure, compares desired HCL configuration with current state, and outputs an execution plan (create/update/destroy) without making changes. Returns exit code `0` when there is zero drift.
* **`terraform apply`:** Executes the planned API calls in dependency order to create, update, or replace resources, and updates `terraform.tfstate` and outputs.
* **`terraform destroy`:** Reads `terraform.tfstate` and deletes all managed resources in reverse dependency order, leaving state empty.

---

## Lab 4: Container Orchestration with Kubernetes

### Purpose of core Kubernetes manifest fields
* **`apiVersion`:** Specifies the Kubernetes API group and version for the resource schema (e.g., `apps/v1` for Deployment, `v1` for Service).
* **`kind`:** Defines the type of Kubernetes object being declared (`Deployment`, `Service`, `ConfigMap`, etc.).
* **`metadata`:** Holds identifying information for the object, such as `name`, `namespace`, `labels`, and `annotations`.
* **`spec`:** Declares the desired state and configuration of the object.
* **`replicas`:** Sets the desired number of identical Pod instances maintained by a Deployment's ReplicaSet.
* **`selector` (`matchLabels`):** Tells the Deployment (or Service) which Pod labels it owns and manages/routes traffic to.
* **`template`:** Defines the Pod specification (metadata labels, containers, images, ports, env vars, probes) used to create new Pods.
* **Service `type`:** Determines how the Service is exposed (`ClusterIP` for internal cluster-only access, `NodePort` for exposing a static port on every node, `LoadBalancer` for external load balancer integration).
* **Service `port`:** The port exposed by the Service itself to callers.
* **Service `targetPort`:** The port on the backing Pod container to which incoming Service traffic is forwarded.

---

## Lab 5: Application Release Management with Helm Charts

### How Helm manages releases across `install`, `upgrade`, `rollback`, and `uninstall`, and revision numbering during rollback
* **`helm install`:** Renders Go templates with `values.yaml` (and `--set` overrides), creates the Kubernetes resources in the target namespace, and records **Revision 1** in release history.
* **`helm upgrade`:** Renders the updated chart/values, applies diffs to existing Kubernetes resources (with `--atomic` rolling back automatically on failure), and increments the revision number (e.g., **Revision 2**).
* **`helm rollback`:** Restores the Kubernetes manifests to the exact snapshot of a specified prior revision (e.g., Revision 1). Importantly, rollback **does not overwrite or delete** past revisions — it creates a **new monotonically increasing revision** (e.g., **Revision 3**) whose state matches Revision 1, preserving a complete audit trail.
* **`helm uninstall`:** Deletes all Kubernetes resources tracked by the release and removes the release record cleanly with zero orphaned objects.

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

### 1. Differentiate between Prometheus and Grafana in a monitoring architecture.
* **Prometheus:** A time-series metrics collection, storage, and alerting engine. It actively **scrapes** `/metrics` endpoints (pull model), stores samples in its TSDB, evaluates **PromQL** queries, and evaluates **alerting rules**.
* **Grafana:** A visualization and dashboarding platform. It connects to data sources like Prometheus, executes PromQL queries, and renders interactive **dashboards/panels** (throughput, latency, error rates, resource usage) for human operators.

### 2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.
* **Metrics** provide raw quantitative telemetry (e.g., `http_requests_total`, `http_request_duration_seconds_bucket`, `up`, CPU/memory usage).
* **Alerts** continuously evaluate thresholds on those metrics (e.g., p95 latency > 0.5s or `up == 0`) to **detect** anomalies automatically and **notify** engineers when SLOs are breached (`pending` → `firing`).
* **Dashboards** visualize historical and live trends across correlated panels (RPS, p95 latency, 5xx error rate, CPU/memory) so engineers can **diagnose** root causes (e.g., correlating a latency spike with CPU saturation or 5xx errors).
