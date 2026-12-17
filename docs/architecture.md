# Architecture Diagrams

## End-to-end lab topology (localhost)

```
                       Windows 11 host (Docker Desktop + VirtualBox + Minikube)
+---------------------------------------------------------------------------------------------+
|                                                                                             |
|  Browser -> http://127.0.0.1:80                                                             |
|      |                                                                                      |
|      v                                                                                      |
|  [Lab 1] Docker Compose network  repo_app-net (bridge)                                      |
|     ssed-frontend (nginx:80) --> ssed-backend (node:3000) --> ssed-postgres:5432            |
|                                       |                  \--> ssed-redis:6379               |
|                                                                                             |
|  [Lab 2] VirtualBox VM 192.168.56.150 (Ubuntu 24.04, NAT + Host-Only)                       |
|     http://192.168.56.150:80 -> taskflow-frontend -> taskflow-backend                      |
|                                        |            \-> taskflow-postgres / taskflow-redis   |
|     pulls images from host registry 192.168.56.1:5000                                      |
|                                                                                             |
|  [Lab 3] Terraform (kreuzwerker/docker) -> ssed-tf-net + 4 containers on http://localhost:8090 |
|     (destroyed after verification; destroy.log saved)                                       |
|                                                                                             |
|  [Lab 4] Minikube (namespace default)                                                       |
|     ssed-frontend-svc (NodePort 30080) -> 3x ssed-frontend pods                             |
|          -> ssed-backend-svc (ClusterIP 3000) -> ssed-backend pod                           |
|                -> ssed-postgres-svc / ssed-redis-svc (ClusterIP)                            |
|                                                                                             |
|  [Lab 5] Helm chart ssed-makeup -> release ssed-release (installed, upgraded, rolled back,  |
|          uninstalled); verify.sh tests lifecycle in a temporary namespace                   |
|                                                                                             |
|  [Lab 6] Monitoring network monitoring-net + external repo_app-net                          |
|     Prometheus:9090  --scrape--> prometheus, backend:3000, node-exporter:9100, cadvisor:8080|
|     Grafana:3000 (provisioned datasource + TaskFlow Overview dashboard)                     |
+---------------------------------------------------------------------------------------------+
```

## Lab 1 request flow

```
client -> host:80 [frontend container: nginx]
                  |-- /        --> static React build (/usr/share/nginx/html)
                  |-- /api/    --> proxy_pass http://backend:3000/api/  (+ Host, X-Real-IP,
                  |                          X-Forwarded-For, X-Forwarded-Proto)
                  `-- /health  --> proxy_pass http://backend:3000/health
                                        |
                                [backend: Express :3000]
                                   |             |
                        [postgres:5432]     [redis:6379]
                        (init.sql)          (tasks cache, 30s TTL)
```

Docker DNS resolves `backend`, `postgres` and `redis` inside `app-net`. No backend port is published.

## Lab 2 registry and VM flow

```
host: docker build/tag --> docker push --> local-registry localhost:5000
                                                     ^
VM 192.168.56.150 (VirtualBox) --pull from 192.168.56.1:5000--+
  taskflow-frontend (80) -> taskflow-backend (3000) -> taskflow-postgres / taskflow-redis
  UFW: allow 22, 80 only. Backend/DB/redis ports not published.
```

## Lab 4 Kubernetes objects

```
Service ssed-frontend-svc (NodePort 80:30080)
        | selector app=ssed-frontend
        v
Deployment ssed-frontend (replicas 3) -> Pods (nginx, BACKEND_HOST=ssed-backend-svc)
        |
        v /api/ , /health
Service ssed-backend-svc (ClusterIP 3000) -> Deployment ssed-backend (1) -> Pods (Express)
        |                                                               |--> ssed-postgres-svc (ClusterIP 5432)
        |                                                               `--> ssed-redis-svc (ClusterIP 6379)
Secret taskflow-secret (env), ConfigMap taskflow-db-init (init.sql)
```

## Lab 5 Helm release objects (per release name, e.g. ssed-release)

```
Deployment <release>-frontend  (replicaCount 3, image repo:image.tag)  -> Service <release>-frontend-svc (service.port)
Deployment <release>-backend   (image backend.image.tag)              -> Service <release>-backend-svc  (ClusterIP 3000)
Deployment <release>-postgres  -> Service <release>-postgres-svc (ClusterIP 5432)
Deployment <release>-redis     -> Service <release>-redis-svc    (ClusterIP 6379)
Secret <release>-secret, ConfigMap <release>-db-init
```

## Lab 6 monitoring data flow

```
backend /metrics  ----+
node-exporter:9100 ---+--> Prometheus:9090 (scrape 5s) --> TSDB --> PromQL / rules (alerts.yml)
cadvisor:8080 --------+                                      |            |
prometheus self ------+                                      v            v
                                                          Grafana:3000  Alerts (pending/firing)
                                                          (datasource: Prometheus, dashboard: TaskFlow Overview)
```
