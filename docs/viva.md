# Viva Questions with Easy Answers

## Docker and Compose (Lab 1)

1. **What is the difference between an image and a container?**
   An image is a read-only template with the app and its dependencies. A container is a running instance of an image with its own writable layer.
2. **Why use a multi-stage Dockerfile for the frontend?**
   Stage 1 builds the React app with Node and Vite. Stage 2 only copies the built `dist/` folder into a small Nginx image. The final image is smaller and has no build tools or Node modules.
3. **Why did we use `npm install` instead of `npm ci`?**
   `npm ci` needs a `package-lock.json`. This project has no lockfile, so `npm ci` fails. `npm install` works without it.
4. **Why are base images pinned (e.g. `node:22.12-alpine` instead of `node:latest`)?**
   Pinned versions make builds repeatable and avoid surprise breaking changes.
5. **What does a user-defined bridge network give you?**
   Automatic DNS resolution by service/container name and isolation from other networks. The default bridge does not provide DNS names.
6. **How does the frontend find the backend without an IP address?**
   Docker's embedded DNS on the shared network resolves the service name `backend` to the container IP.
7. **Why does the backend not publish port 3000?**
   Only Nginx needs to reach the backend. Keeping the port unpublished means the backend cannot be reached directly from the host, which reduces the attack surface.
8. **What are the four proxy headers and why?**
   `Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`. They pass the original host, client IP and protocol to the backend so logging, redirects and access control are correct.
9. **What is a health check in Compose?**
   A command Docker runs inside the container at an interval. `depends_on: condition: service_healthy` waits for it before starting dependent services.
10. **What does `restart: unless-stopped` mean?**
    Docker restarts the container automatically on failure or after daemon restart, unless the user stopped it manually.
11. **How do you check Nginx config syntax and reload without downtime?**
    `nginx -t` tests the config; `nginx -s reload` reloads gracefully. In the container: `docker exec <cid> nginx -t`.

## Registry and VM (Lab 2)

12. **What is a container registry?**
    A server that stores and serves container images by repository and tag (for example `localhost:5000/ssed-frontend:1.0.0`).
13. **Why tag images with a version instead of `:latest`?**
    Version tags identify exactly what is running, allow rollback and make deployments repeatable.
14. **Why is `localhost:5000` inside the VM not the host registry?**
    Each machine has its own localhost. Inside the VM, localhost is the VM. The host is reached by its host-only IP `192.168.56.1`.
15. **What is an insecure registry?**
    A registry that uses plain HTTP (or self-signed HTTPS). Docker refuses plain HTTP unless the address is listed in `insecure-registries` in `daemon.json`.
16. **Why did we add a host-only adapter to the VM?**
    NAT lets the VM reach the internet but does not let the host reach the VM easily. The host-only network gives the VM a fixed host-reachable IP (192.168.56.150) for HTTP and SSH.
17. **What is UFW and what rules were set?**
    Uncomplicated Firewall (iptables front end). Allowed only OpenSSH (22) and 80/tcp inbound, deny other incoming traffic.
18. **Why can Docker-published ports bypass UFW?**
    Docker writes its own iptables rules that are checked before UFW chain rules. That is why we simply do not publish backend/DB/Redis ports.

## Terraform (Lab 3)

19. **What is Infrastructure as Code?**
    Writing infrastructure in versioned text files so it can be reviewed, repeated and automated instead of configured by hand.
20. **What is a provider in Terraform?**
    A plugin that maps Terraform resources to a platform API. Here `kreuzwerker/docker` talks to the Docker Engine API.
21. **What is the Terraform state file?**
    A JSON file where Terraform records the resources it created and their attributes. It is used to plan changes and detect drift. It must not be in Git because it can contain secrets.
22. **Difference between `plan` and `apply`?**
    `plan` only shows what would change. `apply` actually makes the changes and updates state.
23. **What does `terraform plan -detailed-exitcode` return?**
    0 = no changes, 2 = changes present, 1 = error. Exit 0 proves idempotency.
24. **What is idempotency here?**
    Running plan/apply again with the same configuration produces no changes.
25. **What does `terraform destroy` do?**
    Reads the state and deletes every resource Terraform manages, in the right order, then empties the state.
26. **What happens if you edit the `owner` label and apply?**
    Terraform sees a difference in the label and updates the containers in place (or recreates if needed). That demonstrates an infrastructure update.

## Kubernetes (Lab 4)

27. **What is a Pod?**
    The smallest Kubernetes unit: one or more containers that share network and storage.
28. **What is a Deployment?**
    A controller that manages ReplicaSets and Pods. It keeps the requested number of replicas running and supports rolling updates and rollbacks.
29. **What is a Service and why do you need it?**
    Pods have changing IPs. A Service gives a stable virtual IP and DNS name and load-balances to the selected Pods.
30. **ClusterIP vs NodePort vs LoadBalancer?**
    ClusterIP is internal only. NodePort also opens a port on every node. LoadBalancer asks a cloud provider for an external load balancer.
31. **What are `port` and `targetPort`?**
    `port` is the Service port clients use. `targetPort` is the port on the Pod/container the Service forwards to.
32. **How do labels and selectors work?**
    Labels are key/value tags on objects. A selector (e.g. `matchLabels: app: ssed-frontend`) chooses objects with those labels. Deployment selectors must match Pod template labels.
33. **What happens when you delete a frontend Pod?**
    The Deployment's ReplicaSet notices the missing replica and creates a new Pod to reach 3 replicas. This is self-healing.
34. **Why did we use `imagePullPolicy: IfNotPresent`?**
    Images were loaded directly into the Minikube node. IfNotPresent uses the local image and avoids trying to pull it from a registry.
35. **What is a readiness probe vs a liveness probe?**
    Readiness decides whether a Pod receives traffic. Liveness decides whether the container should be restarted.
36. **What is a Secret used for here?**
    Passing database URL, Redis URL, DB credentials and JWT secret to the backend as environment variables without baking them into the image.

## Helm (Lab 5)

37. **What is Helm?**
    The package manager for Kubernetes. A chart is a package of parameterized Kubernetes templates.
38. **What files does a chart need?**
    `Chart.yaml` (metadata), `values.yaml` (defaults) and `templates/` (rendered manifests).
39. **How do values get into templates?**
    With Go templates, for example `image: {{ .Values.image.repository }}:{{ .Values.image.tag }}`.
40. **What is a release?**
    A named installation of a chart in a namespace. Helm stores each revision of the release.
41. **What does `helm rollback release 1` do to revisions?**
    It applies revision 1's manifests as a new revision (e.g. Revision 3). Old revisions are kept, not overwritten.
42. **What is `helm lint --strict`?**
    A static check of the chart for errors and warnings. `--strict` turns warnings into failures.
43. **Why should `metadata.namespace` not be hardcoded in the chart?**
    So the chart can be installed in any namespace; Helm passes `--namespace` and templates use the release namespace automatically.
44. **What is the difference between `install`, `upgrade` and `uninstall`?**
    `install` creates the release (rev 1). `upgrade` applies new values/chart and creates the next revision. `uninstall` deletes the release resources.

## Prometheus and Grafana (Lab 6)

45. **Pull vs push monitoring?**
    Prometheus pulls (scrapes) metrics endpoints. Push means applications send metrics to a collector. Prometheus is mainly pull-based.
46. **What is a time series?**
    A metric name with labels and timestamped values, for example `http_requests_total{method="GET",status="200"}`.
47. **Counter vs gauge vs histogram?**
    Counter only goes up (requests). Gauge can go up or down (temperature, memory). Histogram buckets observations (request duration) so percentiles can be calculated with `histogram_quantile`.
48. **Why use `rate(...)` on a counter?**
    To get the per-second increase over a time window, e.g. requests per second.
49. **What is PromQL?**
    Prometheus Query Language, used to select and calculate on metrics, e.g. `sum(rate(http_requests_total[1m]))`.
50. **What is an alerting rule and what are pending/firing states?**
    A PromQL condition evaluated periodically. When true, the alert is `pending` for the `for:` duration; after that it becomes `firing`.
51. **What is the difference between Prometheus and Grafana?**
    Prometheus collects, stores and evaluates metrics and alerts. Grafana visualizes data from sources like Prometheus in dashboards.
52. **What are Node Exporter and cAdvisor?**
    Node Exporter exposes host metrics (CPU, memory, disk). cAdvisor exposes container CPU/memory metrics.
53. **How was Grafana configured automatically?**
    With provisioning files: a data source YAML and a dashboard provider YAML plus a dashboard JSON, mounted into `/etc/grafana/provisioning` and `/var/lib/grafana/dashboards`.
54. **What alert was demonstrated and how?**
    Stopping `ssed-backend` made `up{job="backend"} == 0`, so `BackendServiceDown` changed to `firing`. Restarting the backend resolved it.
55. **Why did Prometheus join two networks?**
    `monitoring-net` to reach Grafana/exporters and `repo_app-net` (external) to reach `backend:3000/metrics` on the TaskFlow Compose network.
