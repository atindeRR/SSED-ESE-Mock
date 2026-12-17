# Lab 4 - Container Orchestration with Kubernetes (Deployment and Service)

Result: **7/7 PASS** including live Pod deletion self-healing - logs: `evidence/lab4/verify-lab4.log`, `evidence/lab4/k8s-resources.log`, `evidence/lab4/app-functional-test.log`.

## Implementation

Cluster: Minikube v1.39.0, Kubernetes v1.37.0, Docker driver, 2 CPUs, 2200 MB, `MINIKUBE_HOME=D:\MOCKSSED\minikube`.

Images were loaded into the cluster straight from the host Docker daemon (no registry pull inside the cluster):

```bash
for img in localhost:5000/ssed-frontend:1.0.0 localhost:5000/ssed-frontend:2.0.0 \
           localhost:5000/ssed-backend:1.0.0 postgres:16-alpine redis:7-alpine; do
  minikube image load "$img"
done
```

Manifests in `k8s/` (namespace `default`, no namespace hardcoded):

| File | Contents |
| :--- | :--- |
| `01-secret.yaml` | Secret `taskflow-secret` (DB creds, `DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`; local dummy values) |
| `02-configmap-db-init.yaml` | ConfigMap `taskflow-db-init` with `init.sql` |
| `03-postgres.yaml` | Deployment `ssed-postgres` (`postgres:16-alpine`, initdb mount, `emptyDir`, pg_isready probes) + Service `ssed-postgres-svc` ClusterIP 5432 |
| `04-redis.yaml` | Deployment `ssed-redis` (`redis:7-alpine`, redis-cli probes) + Service `ssed-redis-svc` ClusterIP 6379 |
| `05-backend.yaml` | Deployment `ssed-backend` (`localhost:5000/ssed-backend:1.0.0`, `imagePullPolicy: IfNotPresent`, envFrom secret, `/health` probes) + Service `ssed-backend-svc` **ClusterIP** 3000 |
| `06-frontend.yaml` | Deployment `ssed-frontend` **replicas: 3** (`localhost:5000/ssed-frontend:1.0.0`, `IfNotPresent`, `BACKEND_HOST=ssed-backend-svc`, `/` probes) + Service `ssed-frontend-svc` **NodePort** 80 -> targetPort 80 -> nodePort 30080 |

Key details:

- Labels/selectors match (`app: ssed-frontend`, `app: ssed-backend`, etc.).
- The frontend Nginx template reads `BACKEND_HOST=ssed-backend-svc`, so it resolves the ClusterIP Service through kube-dns. The backend is never exposed outside the cluster.
- NodePort 30080 is used in the manifest; verification uses `kubectl port-forward svc/ssed-frontend-svc 18888:80` automatically.

## Commands used

```bash
export PATH="/c/Users/HP/Desktop/MOCKSSED/tools:$PATH"
export MINIKUBE_HOME='D:\MOCKSSED\minikube'
minikube start --driver=docker --cpus=2 --memory=2200
kubectl apply -f k8s/
kubectl rollout status deployment/ssed-postgres
kubectl rollout status deployment/ssed-redis
kubectl rollout status deployment/ssed-backend
kubectl rollout status deployment/ssed-frontend
kubectl get pods -o wide
kubectl get svc ssed-frontend-svc ssed-backend-svc
kubectl port-forward svc/ssed-frontend-svc 18081:80   # app test
./verify.sh -c verify.env --suite lab4 --allow-destructive -v > evidence/lab4/verify-lab4.log 2>&1
```

Self-healing: the verify run (`TC4.6`) deleted one frontend Pod, waited, and confirmed a new Pod with a new UID became Ready and the Deployment returned to 3/3 ready replicas. After the test, 3 frontend Pods were Running and Ready.

## Verification checks

| Test | Check | Result |
| :--- | :--- | :--- |
| TC4.1 | Manifests contain Deployment/Service, apiVersion apps/v1, matchLabels, containerPort, targetPort, explicit Service type | PASS |
| TC4.2 | `kubectl apply --dry-run=server -f k8s` succeeds | PASS |
| TC4.3 | Deployment `ssed-frontend` has >= 3 spec replicas, all ready, 0 unavailable | PASS |
| TC4.4 | All selector-matched Pods are Running and Ready | PASS |
| TC4.5 | Frontend Service is NodePort with >= 3 ready Endpoint IPs; backend Service is ClusterIP | PASS |
| TC4.6 | Delete Pod -> self-healing with a new Pod UID | PASS |
| TC4.7 | Live HTTP traffic through the Service succeeds | PASS |

## Written Question: Purpose of the manifest fields

- `apiVersion`: the Kubernetes API group/version of the object (for example `apps/v1` for Deployments, `v1` for Services, Secrets, ConfigMaps). It selects the correct API schema.
- `kind`: the object type, for example `Deployment` or `Service`.
- `metadata`: identifies the object. Includes `name` and `labels` (and optional annotations). Labels are used to select and group objects.
- `spec`: the desired state of the object. The controller works to make the real state match `spec`.
- `replicas` (in Deployment spec): how many identical Pods the Deployment should keep running. Here 3 for the frontend.
- `selector` (in Deployment spec): the label query (`matchLabels`) that chooses which Pods belong to the Deployment. It must match the Pod template labels.
- `template` (in Deployment spec): the Pod blueprint. Includes Pod `metadata.labels` and `spec.containers` (image, ports, env, probes). New Pods are created from this template.
- Service `type`: how the Service is exposed. `ClusterIP` = internal virtual IP only; `NodePort` = also opens a port on every node (30000-32767); `LoadBalancer` = asks for an external load balancer.
- Service `port`: the port the Service itself listens on (clients connect to this).
- `targetPort`: the port on the selected Pods to which the Service forwards traffic (here containerPort 3000 for backend and 80 for frontend).
