# Lab 5 - Application Release Management with Helm

Result: **6/6 PASS** - logs: `evidence/lab5/helm-lifecycle.log`, `evidence/lab5/verify-lab5.log`.

## Chart: `helm/ssed-makeup`

```
helm/ssed-makeup/
  Chart.yaml            apiVersion: v2, name: ssed-makeup, type: application, version: 1.0.0, appVersion: "1.0.0"
  values.yaml           replicaCount, image.repository/tag/pullPolicy, service.type/port/targetPort/nodePort,
                        backend.*, postgres.*, redis.*, database.*, resources.*
  templates/
    _helpers.tpl        common labels + frontend/backend image helpers
    secret.yaml         <release>-secret
    configmap-db-init.yaml  <release>-db-init (init.sql)
    postgres.yaml       <release>-postgres Deployment + <release>-postgres-svc
    redis.yaml          <release>-redis Deployment + <release>-redis-svc
    backend.yaml        <release>-backend Deployment + <release>-backend-svc (ClusterIP 3000)
    frontend.yaml       <release>-frontend Deployment + <release>-frontend-svc (NodePort)
```

Design points:

- Required override keys are used exactly: `image.tag`, `replicaCount`, `service.port`. They are rendered with `{{ .Values.image.tag }}`, `replicas: {{ .Values.replicaCount }}` and `port: {{ .Values.service.port }}`.
- `image.repository` is `localhost:5000/ssed-frontend`, the same image name loaded into the cluster in Lab 4.
- No `metadata.namespace` is hardcoded anywhere. Everything goes into the Helm release namespace.
- Resource names are prefixed with the release name (for example `ssed-release-frontend-svc`), so the chart does not collide with the Lab 4 resources (`ssed-frontend`, `ssed-frontend-svc`, `ssed-backend-svc`).
- The backend image tag is separate (`backend.image.tag: "1.0.0"`) so upgrading the frontend tag does not need a new backend image.
- `helm lint --strict ./helm/ssed-makeup` passes. `helm template` with `--set image.tag=verify-tag-999 --set replicaCount=7 --set service.port=18443` renders all three overrides.

## Visible UI change for version 2.0.0

`frontend/src/main.jsx` shows a version badge and footer text based on `import.meta.env.VITE_APP_VERSION`. The Dockerfile takes `ARG VITE_APP_VERSION=1.0.0`.

```bash
docker build -t localhost:5000/ssed-frontend:2.0.0 --build-arg VITE_APP_VERSION=2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
minikube image load localhost:5000/ssed-frontend:2.0.0
```

Both `1.0.0` and `2.0.0` images stay loaded in the cluster and in the local registry.

## Manual release lifecycle executed

```bash
helm install ssed-release ./helm/ssed-makeup --set image.tag=1.0.0 --wait --timeout 120s
# Revision 1: deployed, image localhost:5000/ssed-frontend:1.0.0, live JS bundle contains "1.0.0"

helm upgrade ssed-release ./helm/ssed-makeup --set image.tag=2.0.0 --wait --timeout 120s
# Revision 2: deployed, image localhost:5000/ssed-frontend:2.0.0, image bundle contains "2.0.0" (visible badge)

helm rollback ssed-release 1 --wait --timeout 120s
# Revision 3: deployed, description "Rollback to 1", image back to 1.0.0, live bundle contains "1.0.0"

helm history ssed-release
helm uninstall ssed-release --wait
helm list
kubectl get deploy,svc,pods -o name | grep ssed-release   # none left
```

Evidence in `evidence/lab5/helm-lifecycle.log` shows the three revisions:

```
REVISION  STATUS      CHART              DESCRIPTION
1         superseded  ssed-makeup-1.0.0  Install complete
2         superseded  ssed-makeup-1.0.0  Upgrade complete
3         deployed    ssed-makeup-1.0.0  Rollback to 1
```

The verify run with `--allow-destructive` also performs the full lifecycle in a temporary namespace `ssed-helm-*`: install v1 -> rev1, atomic upgrade to v2 -> rev2, rollback to 1 -> rev3, uninstall -> 0 releases and 0 orphan Deployments/Services.

## Verification checks

| Test | Check | Result |
| :--- | :--- | :--- |
| TC5.1 | Chart layout (Chart.yaml, values.yaml, templates/) and `helm lint --strict` | PASS |
| TC5.2 | `helm template` with sentinel tag/replicas/port reflects `--set` overrides | PASS |
| TC5.3 | Sandbox install creates Revision 1, status deployed | PASS |
| TC5.4 | Atomic upgrade to 2.0.0 creates Revision 2 and live image has tag 2.0.0 | PASS |
| TC5.5 | Rollback to 1 creates Revision 3 with "Rollback to 1" and image 1.0.0 | PASS |
| TC5.6 | Uninstall leaves 0 releases, 0 Deployments, 0 Services | PASS |

## Written Question: How Helm manages releases and revision numbering during rollback

- A Helm release is an installed instance of a chart with a name and a namespace. Helm stores each revision as a Secret (default) in the release namespace.
- **install:** renders the chart with the given values, creates the Kubernetes resources, and stores revision 1 as deployed.
- **upgrade:** renders the chart with new values or a new chart version, applies the difference to the cluster, marks the old revision superseded and stores a new revision (2, 3, ...). With `--atomic`, a failed upgrade is rolled back automatically.
- **rollback:** takes the stored manifest/values of a target revision, applies them to the cluster, and records a **new** revision. It does not overwrite or delete the old revisions. So rolling back to Revision 1 when at Revision 2 creates **Revision 3** with description "Rollback to 1". The history stays monotonic and auditable.
- **uninstall:** deletes all resources owned by the latest revision and removes the release records. History can be kept with `--keep-history` if wanted.
