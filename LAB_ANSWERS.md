# SSED-ESE-Mock Written Conceptual Answers

## Lab 1: Multi-Container Networking & Reverse Proxy

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic Service-Name DNS Resolution:** Containers on a user-defined bridge network can resolve each other by service or container name (`backend`, `postgres`, `redis`) using Docker's embedded DNS server (`127.0.0.11`), whereas the legacy default `bridge` network only communicates by IP address unless deprecated `--link` flags are used.
   - **Network Isolation:** User-defined bridges scope traffic only to attached containers, preventing unrelated containers on the default bridge from reaching internal databases or APIs.
   - **Dynamic Attachment & Configurability:** Containers can be connected/disconnected on the fly, and custom subnets, gateways, and MTU settings can be configured per network.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - **Reverse Proxy Role:** Nginx listens on the public entry port (`80`), serves the compiled React SPA static bundle (`/`), and proxies dynamic API requests (`/api/`) and health checks (`/health`) over the internal Docker bridge network to `http://backend:3000`. The backend (`3000`), PostgreSQL (`5432`), and Redis (`6379`) never publish host ports.
   - **Forwarded Headers:** Because Nginx terminates the client TCP connection and opens a new upstream connection to `backend:3000`, the backend would otherwise see Nginx's internal IP and host:
     - `Host $host`: Preserves the original `Host` header requested by the client for virtual hosting, CORS, and redirect URL generation.
     - `X-Real-IP $remote_addr`: Passes the client's actual IP address for logging, auditing, and rate limiting.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain so multi-hop origin IPs are preserved.
     - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client connection used `http` or `https` (critical for secure cookies and redirect URLs).

---

## Lab 2: Container Image Publishing & VM Deployment

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. **Build & Tag with SemVer:** Build deterministic container images from `Dockerfile`s and tag them with an explicit registry prefix and semantic version (avoiding `:latest`), e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`.
2. **Publish to Registry:** Push the tagged images to a reachable container registry (`docker push`).
3. **Prepare Target VM & Firewall:** Provision the Ubuntu VM with Docker installed, configure `ufw` to allow only SSH (`OpenSSH`) and inbound HTTP (`80/tcp`), and keep backend/database ports unpublished so Docker does not bypass `ufw`. If using a local HTTP registry, add `<HOST_IP>:5000` to the VM's `/etc/docker/daemon.json` `insecure-registries`.
4. **Pull & Run on VM:** Authenticate/connect to the registry from the VM, pull the versioned images (`docker pull`), create an isolated bridge network, start PostgreSQL (with `init.sql`), Redis, backend (with runtime `DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), and frontend/Nginx exposing only port `80` in detached mode (`-d`).
5. **Verify:** Confirm containers are `Up` via `docker ps`, verify HTTP `200` on `http://<VM_IP>:80`, and confirm restricted ports (`3000`, `5432`, `6379`) are closed externally.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative Provisioning:** Instead of writing imperative scripts of step-by-step commands, HCL defines the desired end state (`docker_network`, `docker_container`, labels, ports, outputs). Terraform computes the dependency graph and determines what must be created, updated, or destroyed to match that desired state.
   - **Providers:** Plugins (such as `kreuzwerker/docker`) that translate Terraform's declarative resource blocks into concrete API calls against the target platform (Docker Engine, cloud APIs, hypervisors).
   - **State File (`terraform.tfstate`):** Maps real-world provisioned resource IDs and attributes to the HCL configuration, tracks dependencies, enables drift detection and idempotent plans, and must be excluded from Git (via `.gitignore`) because it can contain sensitive attributes.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - `terraform init`: Initializes the working directory, configures the backend, and downloads required provider plugins and modules.
   - `terraform plan`: Refreshes state against real infrastructure, compares desired HCL with current state, and outputs a dry-run execution diff (`+` create, `~` update, `-` destroy) without mutating resources. With `-detailed-exitcode`, exit code `0` indicates zero drift (idempotency).
   - `terraform apply`: Executes the planned API calls in dependency order to converge infrastructure to the desired state and updates `terraform.tfstate` and `output` values.
   - `terraform destroy`: Tears down all resources tracked in the state file in reverse dependency order and leaves an empty state (`0` resources).

---

## Lab 4: Container Orchestration with Kubernetes

**Explain the exact purpose of the following fields in your manifests:**
- `apiVersion`: Specifies the Kubernetes API group and version schema used to parse the resource (e.g., `apps/v1` for Deployment, `v1` for Service).
- `kind`: Declares the Kubernetes object type being defined (e.g., `Deployment`, `Service`, `ConfigMap`).
- `metadata`: Holds identifying attributes such as `name`, `namespace`, and `labels` used for organization and label-selector matching.
- `spec`: Defines the desired state configuration of the resource (replicas, containers, ports, selector, etc.).
- `replicas`: Tells the Deployment's ReplicaSet controller how many identical Pod instances must be kept running and healthy at all times (e.g., `3` for self-healing).
- `selector`: Specifies the label query (`matchLabels` in Deployment, `selector` in Service) used to identify which Pods are owned by the Deployment or targeted by the Service.
- `template`: Defines the Pod specification (`metadata.labels` and `spec.containers`) used by the Deployment to stamp out new Pods.
- `Service type`: Determines how the Service is exposed — `ClusterIP` for internal cluster-only DNS/VIP access (used for `ssed-backend-svc`), `NodePort` to expose a static port (`30080`) on every node's IP, or `LoadBalancer` for cloud external load balancers.
- `port`: The port on which the Kubernetes Service listens to receive incoming traffic from clients or other Pods.
- `targetPort`: The port on the backing Pod container to which the Service forwards received traffic (`80` for frontend Nginx, `3000` for backend API).

---

## Lab 5: Application Release Management with Helm Charts

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
- `helm install`: Renders Go templates (`templates/*.yaml`) with `values.yaml` and `--set` overrides, applies the resulting manifests to the cluster, and stores release metadata as **Revision 1** (`status: deployed`).
- `helm upgrade`: Renders updated templates/values (e.g., `image.tag=2.0.0`), computes a diff against the current live release, updates changed Kubernetes objects in place (supporting `--atomic` and `--wait`), and records **Revision 2**.
- `helm rollback <release> <rev>`: Re-applies the manifest snapshot from the specified historical revision (e.g., Revision 1). **Revision numbering is strictly monotonic**: rolling back to Revision 1 does **not** overwrite or delete Revision 1 or 2; instead, it creates a brand-new **Revision 3** with description `Rollback to 1` so full audit history is preserved.
- `helm uninstall`: Deletes all Kubernetes resources belonging to the release and purges the release record from the namespace, leaving zero orphaned Deployments, Pods, or Services.

---

## Lab 6: Observability, Alerting & Dashboards

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus:** Responsible for **metrics collection, storage, and alerting**. It periodically pulls/scrapes `/metrics` endpoints (`backend:3000/metrics`, `node-exporter:9100`, `cadvisor:8080`), stores time-series data in its TSDB, evaluates PromQL queries, and evaluates alerting rules (`alerts.yml`) to transition alerts from `inactive` -> `pending` -> `firing`.
   - **Grafana:** Responsible for **visualization and dashboarding**. It connects to Prometheus as a data source, executes PromQL queries across panels (throughput, p95 latency, HTTP error rate, CPU/memory), and presents unified interactive dashboards for real-time triage.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics (Detect/Measure):** Application instrumentation (`http_requests_total`, `http_request_duration_seconds_bucket`) and infrastructure exporters (`node_cpu_seconds_total`, `container_memory_working_set_bytes`) continuously capture quantitative health signals.
   - **Alerts (Notify):** Prometheus continuously evaluates threshold rules over those metrics (e.g., p95 latency > 250ms or `up == 0` or 5xx rate > 0) and fires notifications promptly when an SLO is breached.
   - **Dashboards (Diagnose):** Operators open Grafana dashboards upon alert notification to correlate spikes in response latency or 5xx errors against request throughput, container memory, and host CPU saturation to isolate whether the root cause is traffic load, downstream DB latency, resource exhaustion, or process downtime.
