# Lab 5 Evidence — Application Release Management with Helm Charts

## 1. Chart Structure
- `./helm/ssed-makeup/Chart.yaml` (`apiVersion: v2`, `name: ssed-makeup`, `version: 0.1.0`, `appVersion: "1.0.0"`)
- `./helm/ssed-makeup/values.yaml` (`image.repository: localhost:5000/ssed-frontend`, `image.tag: "1.0.0"`, `replicaCount: 3`, `service.port: 80`)
- `./helm/ssed-makeup/templates/` (`frontend-deployment.yaml`, `frontend-service.yaml`, `backend-deployment.yaml`, `backend-service.yaml`, `datastore.yaml`)

## 2. Commands Executed
```bash
helm lint --strict ./helm/ssed-makeup
docker build -t localhost:5000/ssed-frontend:2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
minikube image load localhost:5000/ssed-frontend:2.0.0
./verify.sh -c verify.env --suite lab5 --allow-destructive --strict -v
```

## 3. Verification Output (`--suite lab5 --allow-destructive --strict -v`)
- `TC5.1` PASS (2/2 pts): Helm chart layout valid & passes `helm lint --strict`
- `TC5.2` PASS (4/4 pts): Anti-hardcoding: `--set` overrides dynamically render templates (`image.tag`, `replicaCount`, `service.port`)
- `TC5.3` PASS (3/3 pts): Lifecycle [1/4]: Install v1 (`1.0.0`) in sandbox creates Revision 1
- `TC5.4` PASS (3/3 pts): Lifecycle [2/4]: Atomic upgrade to v2 (`2.0.0`) creates Revision 2
- `TC5.5` PASS (3/3 pts): Lifecycle [3/4]: Rollback to v1 creates monotonic Revision 3; live image reverted to `1.0.0`
- `TC5.6` PASS (3/3 pts): Lifecycle [4/4]: Uninstall cleanly removes all K8s orphans (0 remaining Deployments/Services)
- **Score:** 6/6 PASS (18/18 points, 100%)

## 4. Written Question Answer
Helm manages Kubernetes applications as versioned **releases** using a chart (templates + `values.yaml`):
- **`helm install`**: Renders the chart templates with `values.yaml` (and `--set` overrides), creates the Kubernetes resources in the target namespace, and records **Revision 1** as a release Secret in the cluster.
- **`helm upgrade`**: Renders the updated chart/values, computes a 3-way strategic merge diff against the live cluster state, applies changes (with `--atomic` rolling back automatically on failure), and increments the release to **Revision 2**.
- **`helm rollback <release> <rev>`**: Restores the manifest snapshot of the target revision (e.g., Revision 1) and records it as a **new monotonically increasing revision** (e.g., **Revision 3**), preserving the complete audit history without overwriting Revision 1.
- **`helm uninstall`**: Deletes all Kubernetes resources tracked by the release and purges the release metadata from the namespace.
