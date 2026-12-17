# Lab 4 Evidence: Kubernetes Deployments and Services

**Status:** Completed and Verified (7/7 Passed, 20/20 Points, 100%)

## Configuration File References
- [k8s/frontend-deployment.yaml](../../k8s/frontend-deployment.yaml)
- [k8s/frontend-service.yaml](../../k8s/frontend-service.yaml)
- [k8s/backend-deployment.yaml](../../k8s/backend-deployment.yaml)
- [k8s/backend-service.yaml](../../k8s/backend-service.yaml)
- [k8s/datastore.yaml](../../k8s/datastore.yaml)

## Commands Executed
```powershell
minikube start --driver=docker
minikube image load localhost:5000/ssed-frontend:1.0.0
minikube image load localhost:5000/ssed-backend:1.0.0
minikube image load postgres:16-alpine
minikube image load redis:7-alpine
kubectl apply -f ./k8s
kubectl get pods -o wide
kubectl get deployments
kubectl get services
```
Verification command:
```bash
bash verify.sh -c verify.env --suite lab4 --allow-destructive --strict -v
```

## Actual Verification Results
- **Run ID:** `ssed-verify-20261217-211313`
- **Passed:** 7 | **Failed:** 0 | **Skipped:** 0
- **Score:** 20 / 20 points (100%)
  - `TC4.1`: PASS (2/2) — Static Kubernetes manifest structure verified
  - `TC4.2`: PASS (2/2) — Server-side dry-run passed against active API server
  - `TC4.3`: PASS (3/3) — Deployment `ssed-frontend` healthy (3/3 ready)
  - `TC4.4`: PASS (3/3) — All 3 Pods matching `app=taskflow,tier=frontend` are Running & Ready
  - `TC4.5`: PASS (3/3) — Service `ssed-frontend-svc` (`NodePort`) routing to 3 ready Pod endpoints
  - `TC4.6`: PASS (4/4) — Chaos self-healing verified: terminated `ssed-frontend-6cbfc5d68-48xpn`, recovered 3 ready replicas in 8s
  - `TC4.7`: PASS (3/3) — Service `ssed-frontend-svc` verified live over port-forward (port 80)

## Screenshot Checklist
- [ ] `kubectl get pods`, `kubectl get deployments`, `kubectl get services`
- [ ] Pod deletion & recreation showing new Pod name/age
- [ ] TaskFlow UI accessed via `kubectl port-forward svc/ssed-frontend-svc 8081:80`
- [ ] `verify.sh --suite lab4 --allow-destructive --strict -v` 20/20 PASS

## Written Answers (Simple English): Kubernetes Manifest Fields

- **`apiVersion`**: Specifies which version of the Kubernetes API is used to create the object (for example, `apps/v1` for Deployments and `v1` for Services).
- **`kind`**: Identifies the type of Kubernetes resource being defined (for example, `Deployment`, `Service`, `ConfigMap`, or `Secret`).
- **`metadata`**: Holds identifying information about the resource, such as its `name`, `namespace`, and `labels`.
- **`spec`**: Defines the **desired state** of the resource—what Kubernetes should create and maintain (replica count, container images, ports, service routing rules).
- **`replicas`**: Sets how many identical Pod copies a Deployment should keep running at all times (3 for `ssed-frontend`).
- **`selector`**: Defines the label query (`matchLabels` in Deployment, or `selector` in Service) used to find and manage/route traffic to matching Pods.
- **`template`**: The Pod blueprint inside a Deployment's `spec` that describes the metadata (labels) and container specifications for every Pod created by that Deployment.
- **Service `type`**: Determines how the Service is exposed (`ClusterIP` for internal cluster-only access like `ssed-backend-svc`; `NodePort` or `LoadBalancer` for external access like `ssed-frontend-svc`).
- **`port`**: The port number on which the Kubernetes Service itself listens for incoming requests from clients or other Pods.
- **`targetPort`**: The actual container port inside the Pod to which the Service forwards traffic.
