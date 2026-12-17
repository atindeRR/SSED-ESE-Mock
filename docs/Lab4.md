# Lab 4: Container Orchestration with Kubernetes

## Manifests
- `k8s/01-configmap.yaml` (`taskflow-config`, `taskflow-nginx-config` proxying to `ssed-backend-svc:4000`, `taskflow-db-init`)
- `k8s/02-postgres.yaml` (`taskflow-pg-pvc`, `taskflow-postgres` Deployment, `taskflow-postgres-svc`)
- `k8s/03-redis.yaml` (`taskflow-redis` Deployment, `taskflow-redis-svc`)
- `k8s/04-backend.yaml` (`ssed-backend` Deployment, `ssed-backend-svc` ClusterIP)
- `k8s/05-frontend.yaml` (`ssed-frontend` Deployment with 3 replicas, `ssed-frontend-svc` NodePort `30080`)

## Verification Output (`./verify.sh -c verify.env --suite lab4 --allow-destructive -v`)
```text
[PASS] TC4.1..TC4.7 — 7 / 7 passed | 20 / 20 points
(TC4.6 self-healing recovered 3 ready replicas in 8s after deleting a frontend Pod)
```

## Screenshots
- `screenshots/Lab4/k8s_taskflow_ui.png`

## Written Answer

**Explain the exact purpose of the following fields in your manifests: `apiVersion`, `kind`, `metadata`, `spec`, `replicas`, `selector`, `template`, Service `type`, `port`, and `targetPort`.**
- **`apiVersion`:** Identifies the Kubernetes API group and schema version for the resource (`apps/v1`, `v1`).
- **`kind`:** Specifies the type of Kubernetes object being declared (`Deployment`, `Service`, `ConfigMap`, `PersistentVolumeClaim`).
- **`metadata`:** Contains identifying fields such as `name`, `labels`, and `namespace`.
- **`spec`:** Declares the desired configuration and state for the resource.
- **`replicas`:** Sets the desired number of Pod instances maintained by a Deployment (`3`).
- **`selector`:** Label filter (`matchLabels` in Deployment; key-value map in Service) linking the resource to its managed Pods.
- **`template`:** Pod specification blueprint (`metadata.labels` and `spec.containers`) used by the Deployment to instantiate Pods.
- **Service `type`:** Controls exposure (`ClusterIP` for internal cluster access, `NodePort` to expose port `30080` on cluster nodes, `LoadBalancer` for cloud load balancers).
- **`port`:** The port number exposed by the Kubernetes Service itself.
- **`targetPort`:** The container port on the backing Pods to which the Service forwards traffic.
