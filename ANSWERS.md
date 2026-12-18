# TaskFlow DevOps Lab — Written Conceptual Answers

## Lab 1: Multi-Container Networking & Reverse Proxy

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS resolution:** Containers on a user-defined bridge network can resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`), whereas the default `bridge` network only supports communication by IP address (unless using deprecated `--link`).
   - **Network isolation:** Only containers explicitly attached to the user-defined bridge can communicate with each other, preventing unrelated containers on the host from accessing internal services.
   - **Dynamic attachment:** Containers can be attached to or detached from user-defined networks on the fly without restarting.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx sits at the edge on port `80`, serving the static React build for `/` and proxying `/api/` and `/health` requests internally to `http://backend:3000` over the `app-net` bridge network so the backend never needs to be exposed on a host port.
   - Forwarding headers preserves client context that would otherwise be lost when Nginx opens a new TCP connection to the backend:
     - `Host $host`: Preserves the original `Host` header requested by the client.
     - `X-Real-IP $remote_addr`: Passes the client's actual IP address rather than Nginx's internal container IP.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing/rate-limiting.
     - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client request used `http` or `https`.

---

## Lab 2: Container Image Publishing & VM Deployment

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. **Build & Tag:** Build immutable, semantically versioned images locally (e.g., `docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend` and `ssed-backend:1.0.0`), avoiding `:latest`.
2. **Push to Registry:** Push both tagged images to a reachable container registry (`localhost:5000` or Docker Hub).
3. **Provision & Harden VM:** Launch the Ubuntu VM, install Docker, configure `ufw` to allow only SSH (`22`) and HTTP (`80`), and configure `/etc/docker/daemon.json` (`insecure-registries`) if pulling from a local HTTP registry.
4. **Pull & Run:** Pull the versioned images on the VM (`docker pull`) and start the stack in detached mode (`docker compose -f docker-compose.vm.yml up -d`) with `DATABASE_URL`, `REDIS_URL`, and `JWT_SECRET` configured, publishing only port `80` while keeping backend, PostgreSQL, and Redis internal.
5. **Verify:** Confirm `docker ps` shows the running containers and test `http://<VM_IP>` from the host browser.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative model:** You declare the *desired end state* in HCL (`.tf` files) rather than imperative scripts; Terraform computes the dependency graph and determines what to create, update, or destroy to reach that state.
   - **Providers:** Plugins (e.g., `kreuzwerker/docker`) that translate Terraform's resource schemas into API calls against the target platform (Docker daemon, cloud APIs, hypervisors).
   - **State file (`terraform.tfstate`):** Maps HCL resource definitions to real-world resource IDs and attributes so Terraform can track metadata, detect drift, and compute minimal incremental diffs on subsequent runs.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - `terraform init`: Initializes the working directory, downloads required provider plugins, and configures the backend.
   - `terraform plan`: Refreshes state against real infrastructure and computes a dry-run execution plan showing what will be created, modified, or destroyed without making changes.
   - `terraform apply`: Executes the planned API operations in dependency order and updates the state file.
   - `terraform destroy`: Tears down all resources tracked in the state file in reverse dependency order and removes them from state.

---

## Lab 4: Container Orchestration with Kubernetes

**Explain the exact purpose of the following fields in your manifests:**
- `apiVersion`: Specifies the Kubernetes API group and version used to parse the object schema (e.g., `apps/v1` for Deployment, `v1` for Service).
- `kind`: Declares the Kubernetes resource type (e.g., `Deployment`, `Service`).
- `metadata`: Holds identifying information such as `name`, `namespace`, and `labels`.
- `spec`: Defines the desired state of the resource (replicas, Pod template, ports, selectors).
- `replicas`: Desired number of identical Pod instances maintained by the Deployment's ReplicaSet.
- `selector`: Label query (`matchLabels` in Deployment, `selector` in Service) that determines which Pods the controller or Service targets.
- `template`: The Pod specification template used by the Deployment to create new Pods.
- Service `type`: Controls how the Service is exposed (`ClusterIP` for internal cluster-only access, `NodePort` to expose on each node's IP at a static port, `LoadBalancer` to provision an external load balancer).
- `port`: The port on which the Service itself listens inside the cluster.
- `targetPort`: The container port on the backing Pods to which Service traffic is forwarded.

---

## Lab 5: Application Release Management with Helm Charts

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
- `helm install`: Renders the chart's Go templates using `values.yaml` (and `--set` overrides), applies the resulting Kubernetes manifests, and records the release in the cluster as **Revision 1**.
- `helm upgrade`: Renders updated templates/values, applies the diff to the live Kubernetes resources, and increments the revision number (e.g., **Revision 2**).
- `helm rollback <release> <revision>`: Restores the manifests and values from the target historical revision (e.g., Revision 1) and applies them to the cluster. **Revision numbering is strictly monotonic:** rolling back to Revision 1 does *not* overwrite or delete Revision 1 or 2—it creates a new revision (**Revision 3**) whose state matches Revision 1, preserving a complete audit trail.
- `helm uninstall`: Deletes all Kubernetes resources tracked by the release and removes the release history (unless `--keep-history` is specified).

---

## Lab 6: Observability, Alerting & Dashboards

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus:** Responsible for *metrics collection, storage, and alerting*—it periodically scrapes `/metrics` endpoints, stores time-series data in its TSDB, evaluates PromQL queries, and fires alerting rules.
   - **Grafana:** Responsible for *visualization and dashboarding*—it connects to Prometheus (and other data sources) to query metrics and render interactive time-series graphs, tables, and operational dashboards.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** continuously capture quantitative system signals (request counters `http_requests_total`, latency histograms `http_request_duration_seconds_bucket`, CPU/memory usage).
   - **Alerts** evaluate threshold conditions on those metrics (e.g., p95 latency > 0.5s or `up == 0`) and automatically transition to `pending`/`firing` to notify engineers when an incident occurs.
   - **Dashboards** correlate those metrics visually over time (throughput spikes, latency percentiles, 5xx error rates, resource saturation) so engineers can quickly pinpoint the root cause during an alert.
