# Written Lab Answers (Labs 1–6)

## Lab 1: Multi-Container Networking & Reverse Proxy

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS service discovery:** Containers attached to a user-defined bridge network can resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`), whereas the default `bridge` network requires legacy `--link` flags or hardcoded IP addresses.
   - **Network isolation:** Only containers explicitly attached to the user-defined network can communicate with one another, preventing unrelated containers on the host from reaching internal services.
   - **Dynamic attachment and configurability:** Containers can be attached/detached at runtime without restarting, and subnet/gateway/MTU options can be tailored per network.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx acts as the single public entry point on port `80`: it serves the compiled static React assets from `/usr/share/nginx/html` for `/` and forwards dynamic API and health requests (`/api/` and `/health`) across the internal Docker bridge network to `http://backend:3000`, keeping the backend, PostgreSQL, and Redis unexposed on the host.
   - **Forwarded headers:**
     - `Host $host`: Preserves the original `Host` header requested by the client so the backend knows the external hostname/port.
     - `X-Real-IP $remote_addr`: Passes the client's true IP address rather than Nginx's internal bridge IP.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: Maintains the chain of client and proxy IP addresses for auditing, rate limiting, and logging.
     - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client request arrived over `http` or `https` (critical for redirects, cookies, and URL generation).

---

## Lab 2: Container Image Publishing & VM Deployment

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. **Build and tag with semantic versions:** Build the application images locally and tag them with the target registry and an explicit version tag (e.g., `localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`).
2. **Push to a container registry:** Start/authenticate against the registry and run `docker push` to publish the image layers and OCI manifests.
3. **Prepare the VM and firewall:** Provision the Linux VM with Docker installed, configure `insecure-registries` if using a local HTTP registry, and restrict inbound access with `ufw` to only SSH (`22`) and HTTP (`80`), leaving backend/DB/cache ports unpublished.
4. **Pull and run on the VM:** Create an isolated Docker bridge network on the VM, start PostgreSQL and Redis without host port bindings, pull the versioned backend and frontend images from the registry, and run them in detached mode with the required runtime environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`).
5. **Verify:** Confirm containers are running (`docker ps`), test `http://<VM_IP>`, and confirm restricted ports are unreachable from outside.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - Terraform lets you describe the desired end state of infrastructure in HCL (`.tf` files) rather than writing imperative setup scripts; Terraform computes the dependency graph and executes only the actions needed to reach that state.
   - **Providers** (e.g., `kreuzwerker/docker`) act as plugins that translate HCL resource blocks into API calls against the target platform (Docker Engine, cloud APIs, etc.).
   - **The state file (`terraform.tfstate`)** maps declared HCL resources to real-world resource IDs and attributes, enabling drift detection, dependency tracking, incremental updates, and clean teardown.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - **`terraform init`:** Initializes the working directory, downloads/verifies required provider plugins and modules, and sets up the state backend.
   - **`terraform plan`:** Reads the configuration, refreshes current state from real infrastructure, and produces an execution plan showing creations, in-place updates, replacements, or deletions without making changes.
   - **`terraform apply`:** Executes the planned API operations in dependency order and writes the updated resource metadata to the state file.
   - **`terraform destroy`:** Computes the reverse dependency order and deletes all resources tracked in the state file.

---

## Lab 4: Container Orchestration with Kubernetes

**Explain the exact purpose of the following fields in your manifests:**
- **`apiVersion`:** Specifies the Kubernetes API group and schema version used to validate and parse the resource (e.g., `apps/v1` for Deployments, `v1` for Services).
- **`kind`:** Identifies the Kubernetes object type being declared (e.g., `Deployment`, `Service`, `ConfigMap`).
- **`metadata`:** Holds identifying information about the object, such as `name`, `namespace`, and `labels`.
- **`spec`:** Defines the desired state of the resource (replicas, pod template, service ports, etc.).
- **`replicas`:** Sets the desired number of identical Pod instances maintained by the Deployment's ReplicaSet controller (e.g., `3`).
- **`selector`:** Defines label-matching rules (`matchLabels` in a Deployment, `selector` in a Service) that bind the controller or Service to its target Pods.
- **`template`:** Contains the Pod metadata and Pod `spec` (containers, images, ports, probes, volumes) used whenever the ReplicaSet creates new Pods.
- **Service `type`:** Determines how the Service is exposed (`ClusterIP` for internal cluster-only traffic, `NodePort` to expose a port on every cluster node, `LoadBalancer` to provision an external load balancer).
- **Service `port`:** The virtual port on which the Kubernetes Service listens for incoming traffic.
- **Service `targetPort`:** The actual container port on the backing Pods to which Service traffic is forwarded.

---

## Lab 5: Application Release Management with Helm Charts

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
- **`helm install`:** Renders the chart templates with `values.yaml` (and `--set`/override files), creates the Kubernetes manifests in the target namespace, and stores a release record as **Revision 1** (in a Kubernetes Secret).
- **`helm upgrade`:** Renders updated templates/values, diffs them against the current live release, applies changes to the cluster (with `--atomic` rolling back automatically on failure), and increments the release revision (e.g., **Revision 2**).
- **`helm rollback`:** Restores the manifests/values from an earlier historical revision (e.g., Revision 1). Importantly, **rollback does not overwrite or erase history**—it creates a **new monotonic revision** (e.g., **Revision 3**) whose contents match the target revision, preserving a full audit trail.
- **`helm uninstall`:** Deletes all Kubernetes resources belonging to the release along with its release history secrets (leaving zero orphaned Deployments, Pods, or Services).

---

## Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus** is the **metrics collection, storage, and alerting engine**: it periodically scrapes `/metrics` endpoints (pull model), stores time-series data in its TSDB, evaluates PromQL queries, and evaluates alerting rules (`pending` / `firing`).
   - **Grafana** is the **visualization and dashboarding layer**: it connects to Prometheus (and other data sources) to query metrics and display real-time graphs, tables, and operational dashboards.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** continuously instrument system and application behavior (such as `http_requests_total` by status code and `http_request_duration_seconds_bucket` histograms, plus CPU/memory usage).
   - **Alerts** evaluate threshold/SLO rules against those metrics (e.g., p95 latency > 0.5s or `up == 0` / 5xx spikes) to **detect** regressions automatically and **notify** responders before users report outages.
   - **Dashboards** correlate throughput, latency percentiles, error rates, and host/container resource saturation on a unified timeline so engineers can **diagnose** root causes quickly (for example, distinguishing a CPU bottleneck from a downstream dependency failure).
