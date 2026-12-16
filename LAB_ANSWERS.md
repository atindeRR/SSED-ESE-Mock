# TaskFlow DevOps Labs — Written Answers

## Lab 1

**1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
A user-defined bridge network provides automatic embedded DNS so containers resolve each other by service name (`backend`, `postgres`, `redis`), which the default bridge does not. It also provides better isolation (only attached containers can communicate), lets Compose attach/reconfigure containers without manual `--link`, and allows each app stack to have its own network namespace without name/IP collisions between projects.

**2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
The frontend container runs Nginx serving the built React UI and acting as the public entry point. Requests for `/api/` and `/health` are proxied via `proxy_pass http://backend:3000/...` to the backend over the internal Docker bridge network, so the browser never talks to the backend directly. `Host`, `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto` preserve the original client's host, IP chain, and scheme so the backend can log/audit real clients, generate correct links/redirects, and apply protocol-aware security logic.

## Lab 2

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. Build the images locally with Docker (`docker build`).
2. Tag the images with a registry name and SemVer tag (`localhost:5000/ssed-frontend:1.0.0`, `localhost:5000/ssed-backend:1.0.0`).
3. Run a local registry (`registry:2` on port 5000) and push the images (`docker push`).
4. Ensure the VM can reach the registry and trusts it (`insecure-registries` entry in the VM's `/etc/docker/daemon.json`) and open the required firewall port (`ufw allow OpenSSH`, `ufw allow <web-port>/tcp`).
5. On the VM, `docker pull` the images from the reachable registry address, provide PostgreSQL and Redis plus environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), and start the containers detached, publishing only the web/Nginx port.
6. Verify from the host via `http://<VM_IP>:<port>` and confirm restricted ports remain closed.

## Lab 3

**1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
Terraform lets you describe the desired end state in HCL rather than scripting imperative steps. The `terraform` core builds a dependency graph, computes a plan against current state, and applies only the difference. Providers (`kreuzwerker/docker`) are plugins that translate resources into API calls for a target platform. The state file maps declared resources to real object IDs and attributes, enabling drift detection, idempotent plans, and safe updates/destroys.

**2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
- `init`: downloads providers/modules, initializes backend and lock file.
- `plan`: refreshes state, compares it with configuration, and prints the proposed add/change/destroy actions without changing infrastructure.
- `apply`: executes the approved plan through providers and updates the state.
- `destroy`: plans and deletes all resources tracked in state, then removes them from state.

## Lab 4

**Explain the exact purpose of the following fields: `apiVersion`, `kind`, `metadata`, `spec`, `replicas`, `selector`, `template`, Service `type`, `port`, `targetPort`.**
- `apiVersion`: Kubernetes API group/version used to interpret the object.
- `kind`: object type (Deployment, Service, ConfigMap).
- `metadata`: name, labels, namespace, and other identity data.
- `spec`: desired-state specification of the object.
- `replicas`: number of Pod replicas the Deployment should maintain.
- `selector`: label query matching the Pods managed by the Deployment/Service.
- `template`: Pod template (labels + container spec) used to create Pods.
- Service `type`: how the Service is exposed (ClusterIP internal, NodePort/LoadBalancer external).
- `port`: port exposed by the Service.
- `targetPort`: container port on the Pod the Service forwards to.

## Lab 5

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
Helm renders versioned templates with values and stores each release revision (manifest + values) in cluster Secrets. `install` creates Revision 1; `upgrade` renders a new revision (2, 3, ...) and applies the diff; `rollback` restores the manifest/values of a target revision but records it as a **new monotonic revision** (e.g. rollback to 1 becomes Revision 3), preserving audit history rather than overwriting earlier revisions; `uninstall` deletes the release's Kubernetes objects and release metadata.

## Lab 6

**1. Differentiate between Prometheus and Grafana in a monitoring architecture.**
Prometheus is the metrics collection, storage, and alert-evaluation engine: it scrapes exporters/application `/metrics`, stores time series, evaluates PromQL, and fires alerts via Alertmanager/rules. Grafana is the visualization layer: it queries Prometheus as a data source and renders dashboards, panels, and visual alerts.

**2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures.**
Instrumented services and exporters emit metrics (counters, histograms, gauges) that Prometheus scrapes continuously. Alert rules express symptom thresholds in PromQL (`histogram_quantile` on latency, error-rate counters, `up == 0`); Prometheus evaluates them and transitions alerts to pending/firing to notify responders. Grafana dashboards visualize the same series over time (throughput, latency, 5xx rate, CPU/memory) so responders can correlate a spike or drop with root cause and confirm recovery.
