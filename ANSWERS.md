# SSED ESE Mock — Written Answers

Course: AI316B – Software System Engineering and DevOps
Name-base repo: https://github.com/atindeRR/SSED-ESE-Mock (fork: samvegjain13/SSED-ESE-Mock)

---

## Lab 1: Multi-Container Networking & Reverse Proxy

### Q1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?

1. **Automatic DNS service discovery.** Containers attached to a user-defined bridge resolve each other *by service/container name* through Docker's embedded DNS server (e.g. the frontend reaches the API at `backend:3000`). The default `bridge` network provides no name resolution between containers — only the deprecated `--link` mechanism or hard-coded, fragile IPs would work.
2. **Isolation.** A user-defined network groups only the containers that belong to the application (frontend, backend, postgres, redis). Containers on other networks cannot reach them. The default bridge is a single shared network that every container lands on unless configured otherwise, which widens the attack surface.
3. **Dynamic updates.** When a container restarts and gets a new IP, the embedded DNS server updates automatically, so no configuration change is needed. On the default bridge, IP-based communication breaks on restart.
4. **Cleaner operations.** Multiple user-defined networks can coexist (e.g. a `frontend-net` and a `db-net`) so a container can be attached to several isolated segments at once — a common pattern to keep databases unreachable from the outside world.

In this project `docker-compose.yml` declares the top-level network `taskflow-network` (`driver: bridge`) and attaches all four services to it; the frontend proxies API calls to `backend:3000` purely via DNS, with no published backend/DB/cache ports.

### Q2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.

**Reverse proxy role:** Nginx (inside the `frontend` container, listening on host port 80) is the single public entry point of TaskFlow. It (a) serves the compiled React static bundle, (b) forwards every `/api/...` request to the internal upstream `backend:3000`, and (c) forwards `/health` for health checks. The backend is never published to the host — it is only reachable through Nginx on the internal bridge network. This hides the internal topology, allows TLS termination and caching at the edge, centralises logging/rate-limiting, and lets services be restarted or scaled behind a stable address.

**Purpose of the forwarded headers:**

| Header | Purpose |
| --- | --- |
| `Host $host` | Preserves the hostname the client actually used; without it the backend sees `backend:3000` and may build wrong absolute URLs, redirects or cookies. |
| `X-Real-IP $remote_addr` | Passes the client's real IP address; otherwise every request appears to originate from the proxy container's internal IP. |
| `X-Forwarded-For $proxy_add_x_forwarded_for` | Appends the client IP to any existing `X-Forwarded-For` chain, preserving the full client→proxy hop history for auditing, logging, geo-location and rate limiting. |
| `X-Forwarded-Proto $scheme` | Tells the backend which scheme the client used (`http`/`https`). Essential when TLS terminates at the proxy, so the backend generates correct `https://` links and marks cookies secure. |

---

## Lab 2: Container Image Publishing & VM Deployment

### Q. Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.

1. **Build a versioned image** from the app's Dockerfile and tag it with a registry name and semantic version — `docker build -t localhost:5000/ssed-backend:1.0.0 ./backend` (never ship `:latest`; the tag is the release identifier and rollback anchor).
2. **Run a container registry** (`docker run -d -p 5000:5000 --name local-registry registry:2`) and configure the Docker daemon (`daemon.json → insecure-registries`) to trust the plain-HTTP registry.
3. **Push the image** — `docker push localhost:5000/ssed-backend:1.0.0` makes the digest-addressed image available for distribution, decoupled from the build machine.
4. **Provision the target VM** (here: `vagrant up` with VirtualBox, stable host-only IP `192.168.56.20`), install Docker Engine on it, and add the registry address to *the VM's* `insecure-registries` so it can pull over HTTP from the host (`192.168.56.1:5000`).
5. **Pull on the VM** — `docker pull 192.168.56.1:5000/ssed-backend:1.0.0` (optionally retag to `ssed-backend:1.0.0` locally). This is how the exam images `ssed-frontend:1.0.0` and `ssed-backend:1.0.0` arrived on the VM.
6. **Configure and run the stack** — provide runtime configuration (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET` via `.env`), attach PostgreSQL/Redis, and start in detached mode with `docker compose up -d`. Publish **only** the web port (`80:80`); backend (3000), PostgreSQL (5432) and Redis (6379) stay internal to the VM's bridge network — Docker-published ports bypass ufw, so not publishing them *is* the protection.
7. **Harden the VM firewall** — `ufw allow OpenSSH`, `ufw allow 80/tcp`, `ufw enable`, default deny incoming.
8. **Verify from the outside** — `curl http://192.168.56.20` from the host returns the app UI, restricted ports are unreachable, and `ssh vagrant@192.168.56.20 docker ps` confirms the published containers are `Up`. To update, rebuild → retag (e.g. `1.1.0`) → push → pull → redeploy.

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### Q1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.

**Declarative provisioning:** In Terraform you describe the *desired end state* of infrastructure in HCL (`.tf` files) — what resources should exist and how they relate — not the sequence of commands to create them. Terraform builds a **dependency graph** from that description, compares it against the **current real-world state**, and calculates the minimal set of create/read/update/destroy operations needed to converge reality onto the configuration. Running the same configuration again performs no changes (**idempotency** — verified by `terraform plan -detailed-exitcode` returning exit code `0`). In this lab, `terraform/main.tf` declares a bridge network, a PostgreSQL container + volume, a Redis cache, the backend API, and the frontend container; Terraform derived the correct creation order (network → db/cache → api → web) automatically from the references between resources.

**Providers:** Providers are plugins that translate generic HCL resource types into concrete API calls against a specific platform (Docker, VirtualBox, AWS, …). The `required_providers` block pins the provider (`kreuzwerker/docker ~> 3.0`); `terraform init` downloads it. The `provider "docker" {}` block configures it (here: the local Docker Desktop named pipe). Providers expose the resource types (`docker_container`, `docker_network`, `docker_volume`) and know each platform's semantics — e.g. that changing a Docker container label requires replacing the container.

**State file (`terraform.tfstate`):** Terraform's record of the resources it manages and their current attribute values (IDs, IPs, names). It is the source of truth used to (a) map configuration to real resources, (b) detect **drift** between desired and actual state during `plan`, (c) compute precise diffs instead of re-provisioning everything, and (d) populate `terraform output` values. Because state can contain sensitive data it must never be committed — the repo's `.gitignore` excludes `terraform/` and `*.tfstate*`.

### Q2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?

| Stage | What happens |
| --- | --- |
| **`init`** | Initialises the working directory: downloads the provider plugins pinned in `required_providers` (e.g. `kreuzwerker/docker`) into `.terraform/`, configures the backend that stores the state file, and runs module installation. Safe to re-run; no infrastructure is touched. |
| **`plan`** | Reads the configuration *and* the state file, queries the providers for the current real-world state (refresh), and computes an execution plan: a dry-run diff (`+ create`, `- destroy`, `~ update`, `-/+ replace`) shown for review — e.g. `Plan: 6 to add, 0 to change, 0 to destroy`. `plan -detailed-exitcode` additionally signals drift: `0` = no changes (idempotent), `1` = error, `2` = changes pending. Nothing is created. |
| **`apply`** | Executes the plan against the providers, creating/updating/destroying real resources in dependency order, streaming progress, then writes the resulting attribute values back into the state file and renders any `output` values (here `app_url = http://localhost:8090`). |
| **`destroy`** | The inverse of apply: computes a plan that destroys every managed resource in reverse dependency order (frontend → api → db/cache → volume/network) and removes them from the platform and the state file. The destroy transcript is saved as evidence (`terraform/destroy.log`). |

## Lab 4: Container Orchestration with Kubernetes

### Q. Explain the exact purpose of the following fields in your manifests: `apiVersion`, `kind`, `metadata`, `spec`, `replicas`, `selector`, `template`, Service `type`, `port`, and `targetPort`.

| Field | Purpose |
| --- | --- |
| `apiVersion` | The API group/version of the object schema being declared (e.g. `v1` for core objects like Service/Secret/ConfigMap, `apps/v1` for workloads like Deployment). The API server uses it to validate and decode the manifest into the correct Go types. |
| `kind` | The resource type being created (`Deployment`, `Service`, …). Together with `apiVersion` it identifies exactly which controller/schema handles the object. |
| `metadata` | Identifies the object: `name` (unique per namespace), `namespace`, and `labels`/`annotations`. The `labels` here are the key/value pairs that Services, Deployments and the chaos test use to find and group objects. |
| `spec` | The *desired state* section — what you declare and hand over to the controller. For a Deployment: the replica count and Pod template; for a Service: the type, selector and ports. Controllers continuously reconcile actual state towards `spec`. |
| `replicas` | How many identical Pods the Deployment ReplicaSet must keep alive. (`replicas: 3` for the stateless frontend: if one Pod dies, the ReplicaSet immediately creates a replacement — the self-healing demonstrated in the chaos test.) |
| `selector` | Tells the Deployment's ReplicaSet **which Pods it owns** via `matchLabels`. Any Pod carrying those labels is managed by this Deployment; changing them orphans Pods. Services use the same mechanism to route traffic. |
| `template` | The Pod template — metadata (labels that must match `selector`) + `spec` (containers, images, ports, env, initContainers). It is the cookie-cutter from which every replica Pod is stamped. |
| Service `type` | How the Service is exposed: `ClusterIP` (default — virtual IP reachable only inside the cluster; used for postgres/redis/backend), `NodePort` (opens a static port, here 30080, on every node so the app is reachable from outside), `LoadBalancer` (asks the infrastructure for an external LB). |
| `port` | The port the Service itself listens on **inside** the cluster — the one other Services/Pods connect to (and the one `port-forward` tunnels). |
| `targetPort` | The container port on the Pods that traffic is actually forwarded to. Decoupling `port` from `targetPort` lets the Service present a stable interface while pods change internals (e.g. `port: 80` → `targetPort: 80` for the frontend nginx, `port: 3000` → `targetPort: 3000` for the backend API). |

## Lab 5: Application Release Management with Helm

### Q. Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.

Helm manages releases as **versioned, self-contained snapshots**: every operation renders the chart's Go templates with a set of values, stores the fully-rendered Kubernetes manifests + chart metadata in a release **secret in the target namespace** (`shelm.release.v1/...`), and then applies the diff to the cluster.

* **`install`** — renders the chart with the supplied values (e.g. `--set image.tag=1.0.0`), creates every resource, and records **Revision 1** with status `deployed`. Nothing existed before, so all objects are created.
* **`upgrade`** — re-renders the chart with new values (e.g. tag `2.0.0`), computes the diff against the stored manifests of the previous revision and applies it (here: a rolling Deployment update). A new **Revision 2** is appended; the old revision becomes `superseded` but is kept. `--atomic` watches the rollout and automatically rolls back to the previous revision if it fails.
* **`rollback`** — re-applies the manifests stored in an older revision (Revision 1 → tag 1.0.0 again). Crucially, this does **not** overwrite or resurrect old numbering: Helm appends a brand-new, monotonically increasing revision — **Revision 3, described "Rollback to 1"** — preserving the full audit trail. (After a rollback, history shows `1 superseded → 2 superseded → 3 deployed`.)
* **`uninstall`** — deletes every resource the release created and the release records themselves, leaving zero Deployments/Pods/Services behind (verified in the lab by counting orphans after uninstall).

Revision numbering during rollback: revisions are an **append-only ledger**. Rolling back from Revision 2 to Revision 1 creates Revision 3 whose *content* is Revision 1's; Revision 1 stays in history untouched as `superseded`. This gives reproducibility (every revision can be re-inspected via `helm get manifest`), an auditable trail, and safe forward navigation (you can "roll forward" again by rolling back to Revision 2, creating Revision 4).

## Lab 6: Observability, Alerting & Dashboards

### Q1. Differentiate between **Prometheus** and **Grafana** in a monitoring architecture, clearly stating the primary responsibility of each.

**Prometheus is the metrics *collection and alerting engine*; Grafana is the *visualisation layer*.** They are complementary, not overlapping:

| Concern | Prometheus | Grafana |
| --- | --- | --- |
| Primary responsibility | **Collect, store, and evaluate metrics.** It pulls (scrapes) numeric time-series from HTTP `/metrics` endpoints on a schedule, stores them in its own TSDB, evaluates PromQL queries and alerting rules against them, and fires alerts to the Alertmanager. | **Query, visualise, and explore.** It stores no metrics itself; it connects to Prometheus (or any data source), runs the PromQL queries you configure, and renders them as graphs, gauges and dashboards. |
| Data model | Pull-based time series identified by metric name + label sets (`http_requests_total{route="/tasks",status="200"}`), with a dimension query language (PromQL). | Rendered panels bound to queries against the data source; supports templating variables, annotation events, and alert visualisation. |
| Alerting | Evaluates `alerting rules` continuously (`up == 0`, latency quantiles, error rates) and transitions alerts `inactive → pending → firing`. | Can display alert state on panels, but alert *evaluation* remains Prometheus's job in this architecture. |
| In this lab | Scrapes `taskflow-backend:3000/metrics`, `node-exporter:9100`, `cadvisor:8080` and itself; loads `alerts.yml` via `rule_files`; answers PromQL at `:9090`. | Auto-provisioned with the Prometheus data source (uid `prometheus`) and the "TaskFlow — Application Overview" dashboard (5 panels) at `localhost:3030` (host port 3030 → container 3000, keeping 127.0.0.1:3000 free for Lab 1's backend-port security check). |

### Q2. Explain how **metrics**, **alerts**, and **dashboards** work together to detect, notify, and diagnose slow response times and intermittent failures in production.

1. **Detect — metrics.** Every component continuously exposes numeric telemetry (request counters, latency histograms, CPU time, `up` gauges). Prometheus scrapes them every 15s, so the cluster's live state is always a query away. Slow responses show up as rising `http_request_duration_seconds_bucket` quantiles; failures as `up == 0` or growing `http_requests_total{status=~"5.."}`.
2. **Notify — alerts.** Alerting rules turn metrics into decisions: `TaskFlowHighResponseLatency` fires when the p95 stays above 500 ms for 1 minute, `TaskFlowServiceDown` when a target is unreachable for 30 s, `TaskFlowHighHTTPErrorRate` on sustained 5xx. The `for:` durations filter transient blips from real incidents; transitions are visible (`pending → firing`) and can be routed (email/Slack/PagerDuty) through Alertmanager.
3. **Diagnose — dashboards.** When an alert fires, the on-call engineer opens the Grafana dashboard: the *Request Throughput* and *p95 Latency* panels show when the degradation started and whether it correlates with a traffic spike; the *Error Rate* panel distinguishes slow-but-succeeding from failing requests; the *Node CPU* and *Container CPU* panels reveal whether the cause is resource exhaustion. Correlating the alert timestamp with the dashboard's time axis turns "something is slow" into "container X started saturating CPU at 14:32, causing the latency spike" — which is exactly the fix signal.
4. **The loop.** Metrics feed alerts (detect + notify) and dashboards (diagnose); post-incident insights become new panels and new alert rules, continuously tightening the feedback loop. In this lab the chain was exercised live: Prometheus scrapes 4 UP targets, 3 alerting rules are loaded, and the Grafana dashboard renders live PromQL for throughput, latency, errors and CPU.

---

*All six labs completed.*

