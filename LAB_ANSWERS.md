# TaskFlow DevOps Lab — Conceptual Questions & Answers

## Lab 1: Multi-Container Networking & Reverse Proxy

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS resolution:** Containers attached to a user-defined bridge network (`app-net`) can resolve one another by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`), whereas the default `bridge` network requires legacy `--link` flags or hardcoded container IP addresses.
   - **Network isolation & scoping:** Only containers explicitly attached to the user-defined network can communicate on it, keeping internal tiers (`backend`, `postgres`, `redis`) isolated from unrelated containers and the host.
   - **Dynamic attachment/detachment:** Containers can be connected or disconnected from a user-defined network without recreating them.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx listens on the public entry point (`:80`), serves the static React build for `/`, and terminates/forwards `/api/` and `/health` requests internally to `http://backend:3000` over the Docker bridge network so the backend never needs to expose a host port.
   - Forwarding headers preserves the original client context that would otherwise be overwritten by the proxy hop:
     - `Host $host`: preserves the requested hostname.
     - `X-Real-IP $remote_addr`: passes the direct client IP address.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: appends the client IP chain across proxy hops for logging/rate-limiting.
     - `X-Forwarded-Proto $scheme`: tells the backend whether the client connected over `http` or `https`.

---

## Lab 2: Container Image Publishing & VM Deployment

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. **Build & Tag:** Build the application images from their `Dockerfile`s and tag them with explicit semantic versions pointing to the registry (e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`).
2. **Push to Registry:** Ensure the local/remote OCI registry is running and push the tagged images (`docker push`).
3. **Prepare Target VM:** Provision the Ubuntu VM, install Docker Engine, configure `insecure-registries` in `/etc/docker/daemon.json` if using a plain-HTTP registry, and lock down the host firewall (`ufw`) to allow only SSH (`22`) and HTTP (`80`).
4. **Pull & Run on VM:** Create an isolated bridge network on the VM, pull the versioned images (`docker pull`), start backing services (`postgres`, `redis`) and `backend` without publishing host ports, and run `frontend` in detached mode publishing only port `80:80`.
5. **Verify:** Confirm via `docker ps`, external HTTP requests to `http://<VM_IP>`, and negative port scans that restricted backend/DB ports remain unreachable.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative model:** You declare the desired end-state resources (networks, containers, labels, outputs) in `.tf` files rather than imperative step-by-step scripts; Terraform computes the dependency graph and reconciles actual infrastructure to match.
   - **Providers:** Plugins (e.g., `kreuzwerker/docker`) that translate HCL resource definitions into concrete API calls against the target platform (Docker daemon, cloud APIs, hypervisors).
   - **State file (`terraform.tfstate`):** Maps HCL resource addresses to real-world resource IDs and attributes so Terraform can track ownership, compute accurate diffs, and detect drift without recreating unchanged resources.

2. **What happens during each of the four core Terraform lifecycle stages?**
   - `terraform init`: Initializes the working directory, configures the backend, and downloads required provider plugins and locks versions (`.terraform.lock.hcl`).
   - `terraform plan`: Refreshes state against real infrastructure, compares it with the HCL configuration, and outputs a dry-run execution plan showing creates, updates, and destroys.
   - `terraform apply`: Executes the planned API calls in dependency order to create/update/delete resources and updates `terraform.tfstate` and outputs.
   - `terraform destroy`: Reads `terraform.tfstate` and tears down all Terraform-managed resources in reverse dependency order.

---

## Lab 4: Container Orchestration with Kubernetes

**Explain the exact purpose of each manifest field:**
- `apiVersion`: Specifies the Kubernetes API group and version used to parse the object schema (e.g., `apps/v1` for `Deployment`, `v1` for `Service`).
- `kind`: Declares the Kubernetes resource type (`Deployment`, `Service`, `ConfigMap`, etc.).
- `metadata`: Holds identifying attributes such as `name`, `namespace`, and `labels`.
- `spec`: Defines the desired state of the resource (replicas, pod template, ports, service type).
- `replicas`: Target number of identical Pod instances maintained by the Deployment's ReplicaSet controller.
- `selector`: Label query (`matchLabels` on a Deployment; `selector` map on a Service) determining which Pods the controller or Service manages/routes to.
- `template`: Embedded Pod specification (`metadata.labels` + `spec.containers`) used to stamp out each replica Pod.
- Service `type`: Controls how the Service is exposed (`ClusterIP` for internal cluster-only access; `NodePort` or `LoadBalancer` for external access).
- `port`: The port on which the Kubernetes Service itself listens.
- `targetPort`: The container port on the backend Pods to which the Service forwards traffic.

---

## Lab 5: Application Release Management with Helm Charts

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
- `helm install`: Renders Go templates with `values.yaml` (plus `--set`/`-f` overrides), creates all Kubernetes resources in the target namespace, and records **Revision 1** as a release secret in the cluster.
- `helm upgrade`: Computes a diff against the previous release manifest, patches/updates Kubernetes resources (with `--atomic` reverting automatically on failure), and creates a new revision (**Revision 2**).
- `helm rollback <release> <rev>`: Re-applies the manifest snapshot from the specified historical revision (e.g., Revision 1) and records a **new monotonically increasing revision number** (e.g., **Revision 3**, never overwriting Revision 1) so full audit history is preserved.
- `helm uninstall`: Deletes all Kubernetes resources tracked by the release and removes release history metadata from the cluster.

---

## Lab 6: Observability, Alerting & Dashboards

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus:** Pull-based time-series database and alerting engine responsible for scraping `/metrics` endpoints (`taskflow-backend`, `node-exporter`, `cadvisor`), storing numeric time-series data in TSDB, evaluating PromQL expressions, and firing alerting rules.
   - **Grafana:** Visualization and dashboarding platform responsible for querying data sources (like Prometheus via PromQL) and rendering interactive graphs, gauges, and operational dashboards.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** continuously capture quantitative system behavior (`http_requests_total`, `http_request_duration_seconds_bucket`, CPU/memory usage).
   - **Alerts** evaluate PromQL thresholds over those metrics (`HighRequestLatency`, `TaskFlowBackendDown`, `HighHttp5xxErrorRate`) to automatically detect anomalies and notify engineers when SLOs are breached.
   - **Dashboards** correlate request throughput, p95 latency, error rates, and host/container resource usage on a shared timeline so engineers can rapidly diagnose root causes (e.g., CPU saturation vs. downstream database stalls).
