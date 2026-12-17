# TaskFlow (AI316B) — Written Conceptual Questions

## Lab 1: Multi-Container Networking & Reverse Proxy

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS service discovery:** Containers on a user-defined bridge network can resolve each other by service/container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`), whereas the default `bridge` network only supports communication by IP address (unless using deprecated `--link`).
   - **Network isolation:** Only containers explicitly attached to the user-defined network can communicate with each other, isolating application tiers from unrelated containers on the host.
   - **Dynamic attach/detach:** Containers can be connected to or disconnected from user-defined networks on the fly without recreating the container.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx listens on host port `80`, serves the built React static assets for `/`, and proxies `/api/` and `/health` requests over the internal `app-net` bridge network to `http://backend:3000`. The backend, PostgreSQL, and Redis never publish host ports.
   - Forwarding headers ensures the Express backend sees the real client context instead of Nginx's internal IP/host:
     - `Host $host`: preserves the original `Host` header requested by the client.
     - `X-Real-IP $remote_addr`: passes the client's actual IP address.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: appends the client IP to the proxy chain for logging, rate limiting, and auditing.
     - `X-Forwarded-Proto $scheme`: tells the backend whether the original client request used `http` or `https`.

---

## Lab 2: Container Image Publishing & VM Deployment

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. **Build & Tag:** Build the application image locally with a semantic version tag pointing to the registry (e.g., `docker build -t localhost:5000/ssed-backend:1.0.0 ./backend`).
2. **Push to Registry:** Push the tagged image to an accessible OCI registry (`docker push localhost:5000/ssed-backend:1.0.0`).
3. **Prepare the Remote VM:** Provision the VM, install Docker, configure `insecure-registries` (if using a local HTTP registry via `<HOST_IP>:5000`), and configure `ufw` to allow only SSH and port `80/tcp`.
4. **Pull & Run on VM:** On the VM, pull the versioned images from the registry and start the database, cache, backend (internal network only), and frontend/Nginx (publishing port `80` only) in detached mode (`-d`) with the required environment variables.
5. **Verify:** Confirm the containers are healthy (`docker ps`) and test the application endpoint from the host (`http://<VM-IP>`).

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative provisioning:** You describe the desired end state of resources in `.tf` files rather than imperative step-by-step commands; Terraform computes the dependency graph and determines what to create, update, or destroy.
   - **Providers:** Plugins (such as `kreuzwerker/docker`) that translate Terraform's resource schemas into API calls against the target platform.
   - **State file (`terraform.tfstate`):** Maps the declared HCL resources to real-world resource IDs and attributes, enabling Terraform to detect drift, compute minimal diffs during `plan`, and safely manage updates and `destroy`.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - `terraform init`: Initializes the working directory, configures the backend, and downloads required provider plugins.
   - `terraform plan`: Reads current state, refreshes real infrastructure attributes, compares them to the `.tf` configuration, and outputs an execution plan without making changes.
   - `terraform apply`: Executes the planned API calls in dependency order to reach the desired state and updates `terraform.tfstate`.
   - `terraform destroy`: Tears down all resources tracked in `terraform.tfstate` in reverse dependency order and removes them from state.

---

## Lab 4: Container Orchestration with Kubernetes

**Explain the exact purpose of the following fields in your manifests:**
- `apiVersion`: Specifies the Kubernetes API group and version for the object schema (e.g., `apps/v1` for Deployment, `v1` for Service).
- `kind`: Declares the resource type being defined (`Deployment`, `Service`, etc.).
- `metadata`: Holds identifying information such as `name`, `namespace`, and `labels`.
- `spec`: Defines the desired state and configuration of the resource.
- `replicas`: Specifies the desired number of identical Pod instances maintained by the Deployment's ReplicaSet.
- `selector`: Defines label matching rules (`matchLabels` in Deployment; key-value map in Service) used to identify which Pods are managed or targeted.
- `template`: The Pod blueprint embedded in a Deployment that specifies Pod metadata/labels and container specs (image, ports, env, probes).
- `Service type`: Controls how the Service is exposed (`ClusterIP` for internal cluster-only access, `NodePort` to expose on each node's IP at a static port, `LoadBalancer` for external load-balancer provisioning).
- `port`: The port on which the Service itself listens for incoming cluster/external traffic.
- `targetPort`: The port on the target Pod container to which the Service forwards traffic.

---

## Lab 5: Application Release Management with Helm Charts

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
- `helm install`: Renders the chart's Go templates with `values.yaml` (and `--set` overrides), submits the resulting Kubernetes manifests to the cluster, and stores the release metadata as **Revision 1**.
- `helm upgrade`: Renders the updated chart/values, applies the diff to the live Kubernetes resources, and records a new revision (e.g., **Revision 2**).
- `helm rollback`: Reverts the cluster resources to the manifests and values of a specified prior revision (e.g., Revision 1). Importantly, **rollback does not overwrite or delete history; it creates a new monotonically increasing revision (e.g., Revision 3)** whose description notes `Rollback to 1`.
- `helm uninstall`: Deletes all Kubernetes resources associated with the release from the namespace and removes the release history (unless `--keep-history` is specified).

---

## Lab 6: Observability, Alerting & Dashboards

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus** is a time-series metrics collection, storage, and alerting engine: it scrapes `/metrics` endpoints on a schedule, stores samples in its TSDB, evaluates PromQL queries, and triggers alerting rules.
   - **Grafana** is a visualization and dashboarding platform: it queries data sources (like Prometheus) using PromQL and renders interactive graphs, panels, and dashboards for operators.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** (`http_requests_total`, `http_request_duration_seconds`, `up`, container CPU/memory) continuously record system behavior at high resolution.
   - **Alerts** evaluate PromQL thresholds (e.g., p95 latency > 0.5s or `up == 0` / 5xx rate) and automatically notify engineers when an SLO is breached.
   - **Dashboards** provide correlated visual panels (throughput, p95 latency, 5xx error rate, CPU/memory) so engineers can immediately inspect trends, pinpoint whether a spike is due to load, resource saturation, or failing dependencies, and verify recovery.
