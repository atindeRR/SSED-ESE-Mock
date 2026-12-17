# TaskFlow conceptual answers

Abhishek Tripathi | 202401100300010 | CSE AI | Section A

## Lab 1 — Networking and reverse proxy

A user-defined bridge provides service-name DNS and limits membership to attached containers. The default bridge lacks automatic name discovery between ordinary containers. A replaced API container can receive another address while its service name stays stable.

Nginx serves the React build and forwards /api/ and /health to backend:3100. Host preserves the requested hostname, X-Real-IP records the immediate client, X-Forwarded-For extends the proxy chain and X-Forwarded-Proto records the scheme. The API should trust forwarded metadata only from known proxies.

## Lab 2 — From build to VM

Build each image, tag it with a registry address and version, push it and check the manifest digest. Establish a trusted registry connection on the VM and pull the same tags. Supply runtime secrets locally, mount the initialization SQL and persistent volume, then start Compose. Check container health, HTTP and restricted ports from outside the VM.

## Lab 3 — Terraform lifecycle

HCL describes the desired resources. The Docker provider reads and changes objects through the engine API. State maps resource addresses to object IDs and attributes so Terraform can compare configuration with refreshed infrastructure. Protect state because it may contain sensitive data.

Init installs providers and sets up state. Plan previews changes and identifies replacements. Apply executes the dependency graph and updates state. Destroy removes managed objects in dependency order. The Compose network is a data source, so it survives preview teardown.

## Lab 4 — Kubernetes fields

apiVersion selects an API group and version. kind identifies the resource type. metadata supplies identity and labels. spec declares desired behavior. In a Deployment, replicas sets the desired Pod count, selector identifies managed Pods and template defines their labels and containers.

A Service selector matches Pod labels. type controls exposure. ClusterIP keeps the API internal and NodePort exposes the UI on node port 30080. port is the Service listener and targetPort is the destination Pod port. The frontend maps 80 to 80.

## Lab 5 — Helm revisions

Install renders the chart and records revision 1. Upgrade renders new values and records revision 2. Rolling back to revision 1 creates revision 3 with the earlier configuration, preserving history. Uninstall removes managed objects and normally deletes release history. A rollback does not restore database contents.

## Lab 6 — Metrics and incident response

Prometheus scrapes and stores time series, runs PromQL and evaluates alert rules. Grafana queries that data source and plots the results. Graphs show when an incident began and how it affected users.

Request counters provide throughput and error rates. Histogram buckets estimate p95 latency. A persistent breach moves a rule from pending to firing. Alertmanager can route notifications in production. Compare availability, latency, load and CPU to isolate a failure, then confirm recovery. This lab recorded alert states locally.
