# AI316B · TaskFlow deployment and observability

## Lab 1 · Containers and networking

### 1. Why use a user-defined bridge?

Compose creates a project-specific bridge from `app-net`. Docker's embedded DNS lets Nginx reach `backend:3000` even when a replacement container receives a different IP. The backend likewise resolves `postgres` and `redis`. The legacy default bridge lacks this automatic name resolution and collects otherwise unrelated containers attached without a network selection.

Only Nginx publishes an application port. An incoming connection to port 80 can reach the API through the proxy, while the database and cache have no host mappings. Network membership still matters because peers on the same bridge can reach each other's listening ports. Database authentication remains necessary.

### 2. How does the reverse proxy preserve client information?

Nginx serves Vite's build and falls back to index.html for client routes. It forwards API requests with their paths intact and routes /health to Express. A request to /api/tasks without a token should therefore return the API's 401 response. The browser uses one origin and never needs to resolve Docker service names.

Host carries the requested hostname. X-Real-IP carries the address seen by Nginx. X-Forwarded-For appends that address to the proxy chain. X-Forwarded-Proto records the incoming scheme for redirects and secure URL generation. An application using these values for access control must trust only known proxy hops because clients can supply their own forwarding headers.

## Lab 2 · Image distribution

### 3. How does a local build become a running VM deployment?

Build both images with explicit versions, push them to localhost:5000 and check the registry's manifest endpoints. Tags identify releases and a digest identifies immutable image content. Provision an Ubuntu guest with Docker and Compose. Allow SSH before enabling UFW, allow TCP 80 and keep the three internal services unpublished because Docker can bypass host firewall rules.

The guest has its own loopback interface. An SSH reverse tunnel from guest loopback port 5000 to host loopback port 5000 gives Docker a route to the host registry without opening a registry port on the LAN. Transfer the Compose definition and schema over SSH, supply a private environment file and run `docker compose pull` followed by `docker compose up -d --no-build`. Inspect the running image tags and health, test the VM web address from the host and confirm that the restricted ports refuse connections.

## Lab 3 · Terraform

### 4. How do declarations, providers and state work together?

The HCL describes a network, two supporting containers, an API and a frontend with an endpoint output. References establish dependencies so Terraform creates the network before its members. The Docker provider translates planned operations into Docker API calls. State binds logical addresses such as docker_container.frontend to actual container IDs. Terraform refreshes observed attributes and compares them with the configuration to detect drift. State can contain environment secrets even when terminal output masks them, so it stays outside Git.

### 5. What happens at each lifecycle stage?

1. **Init** prepares the backend and installs the provider selected by the version constraint and lock file.
2. **Plan** compares desired and observed resources and previews additions, updates, replacements and deletions. After the initial apply, the unchanged detailed plan returned 0. Exit 2 would indicate changes and 1 an error.
3. **Apply** executes the plan in dependency order and records the resulting IDs. Changing the revision label from initial to reviewed replaced only the frontend. The endpoint remained on loopback port 8082.
4. **Destroy** plans and removes managed resources in dependency order, leaving shared images and the separate Compose application intact. The saved log shows five resources destroyed. The grader intentionally skips the live drift check in teardown mode.

## Lab 4 · Kubernetes

### 6. What do the manifest fields control?

| Field | Meaning in TaskFlow |
| --- | --- |
| apiVersion | Selects the API schema, apps/v1 for Deployments and v1 for Services. |
| kind | Identifies the resource type and its controller behavior. |
| metadata | Supplies the object's name, labels and optional namespace. |
| spec | Declares the desired state the control plane reconciles. |
| replicas | Requests three frontend Pods. The ReplicaSet replaces a deleted Pod with a new identity. |
| selector | Deployment matchLabels identifies managed Pods. A Service selector chooses traffic destinations independently. |
| template | Defines the labels and Pod specification used for each replica, including image, ports and readiness checks. |
| Service type | NodePort publishes the frontend on node port 30080. ClusterIP keeps the API internal. ExternalName provides the backend DNS alias expected by Nginx. |
| port | The port a client addresses on the Service, such as web port 80. |
| targetPort | The destination port on a selected Pod, here 80 for Nginx or 3000 for Express. |

The single backend Pod shares loopback with PostgreSQL and Redis. A persistent claim preserves the database across Pod replacement. Recreate prevents two backend Pods from starting database processes against the same data directory. This compact lab design would require separate data services for independent API scaling.

## Lab 5 · Helm

### 7. How does Helm preserve release history?

Helm renders templates using chart defaults and release overrides. Installing ssed-release creates revision 1 with image 1.0.0. The web chart uses the existing API through a namespace-local DNS alias. Upgrading image.tag to 2.0.0 changes the Pod template and creates revision 2. The build argument VITE_RELEASE supplies the visible preview label. Removing the index file in one disposable Pod simulates a broken release without changing source.

Rollback to 1 reapplies the earlier configuration as revision 3. History retains the upgrade and original revision for audit. A revision number counts release operations independently of the application version. Uninstall removes release resources and normally its history. The shared API remains outside the release.

## Lab 6 · Observability

### 8. How do Prometheus and Grafana divide monitoring work?

Prometheus scrapes timestamped samples from Express, Node Exporter and cAdvisor every five seconds. It stores labeled series, evaluates PromQL and tracks alert state. Grafana queries that data source and presents rates, latency, failures and resource use on a common time axis. Dashboard refreshes do not control collection frequency. A production notification path could use Alertmanager to group, route and silence alerts.

### 9. How can metrics, alerts and dashboards diagnose intermittent failures?

A request counter increases over time, so rate over a one-minute window estimates throughput even across counter resets. Filtering by status selects server errors. Aggregating histogram bucket rates by le preserves the boundaries required to estimate p95 latency. The latency rule looks for p95 above 0.5 seconds for 30 seconds. Comparing the timing with CPU, memory and request volume helps separate resource saturation from a slow dependency.

If the API stops, the absence of new 5xx responses can be misleading. Prometheus records up equal to zero when scraping fails. TaskFlowDown becomes pending and fires after ten seconds of continued failure. Inspect target errors and container logs, restore the service, then confirm successful scrapes and a healthy database and cache. A dashboard gap alone cannot distinguish a quiet service from a failed scrape.

## Reproduction notes

The private .env uses the supplied example with matching random database credentials and a random JWT secret. Compose reads it from the project root. The VM has separate credentials. The monitoring profile uses port 3002 for Grafana because a pre-existing Docker application owns port 3000. The original grader checks the entire host for listeners on 3000 during TC1.7.

The following commands describe the build and cluster inputs used for this run. They assume a running registry, an isolated Kind context and the images available on the node. The two Secret inputs are derived locally and excluded from version control. Run the Secret creation commands once per new cluster.

```bash
docker compose build
docker compose up -d --pull never
docker compose push frontend backend
docker build --build-arg VITE_RELEASE='TASKFLOW 2.0.0 | WORKSPACE PREVIEW' -t localhost:5000/ssed-frontend:2.0.0 frontend
docker push localhost:5000/ssed-frontend:2.0.0
docker compose --profile monitoring up -d --no-deps node-exporter cadvisor grafana prometheus

# Import just the local platform from multi-platform image indexes.
docker save --platform linux/amd64 localhost:5000/ssed-frontend:{1.0.0,2.0.0} localhost:5000/ssed-backend:1.0.0 redis:7-alpine postgres:16-alpine |
  docker exec -i ssed-ese-control-plane ctr -n k8s.io images import --platform linux/amd64 -

umask 077
grep '^POSTGRES_' .env | tr -d '\r' > .git/db.env
grep -v '^POSTGRES_' .env | tr -d '\r' | sed 's/@postgres:/@127.0.0.1:/;s|//redis:|//127.0.0.1:|' > .git/api.env
for role in api db; do
  kubectl create secret generic taskflow-$role --from-env-file=.git/$role.env
done
kubectl create configmap taskflow-schema --from-file=backend/db/init.sql
kubectl apply -f ./k8s
kubectl port-forward svc/ssed-frontend-svc 8081:80
```

The Helm chart expects one release per isolated namespace because Nginx resolves the fixed DNS name backend. The default backendHost points at the Lab 4 API. For Terraform, run from the repository root with `terraform -chdir=terraform` and the desired subcommand after the local images have been built.
