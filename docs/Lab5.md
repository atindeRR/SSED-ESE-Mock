# Lab 5: Application Release Management with Helm Charts

## Chart Files (`./helm/ssed-makeup`)
- `helm/ssed-makeup/Chart.yaml` (`apiVersion: v2`, `name: ssed-makeup`)
- `helm/ssed-makeup/values.yaml` (`replicaCount`, `image.repository`, `image.tag`, `service.port`)
- `helm/ssed-makeup/templates/` (`_helpers.tpl`, `configmap.yaml`, `deployment.yaml`, `service.yaml`)

## Verification Output (`./verify.sh -c verify.env --suite lab5 --allow-destructive -v`)
```text
[PASS] TC5.1..TC5.6 — 6 / 6 passed | 18 / 18 points
(Install Rev 1 -> Upgrade 2.0.0 Rev 2 -> Rollback to 1 Rev 3 -> Uninstall with 0 orphans)
```

## Written Answer

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
Helm packages Kubernetes manifests into parameterized charts and tracks each deployment as a named release in Kubernetes Secrets within the target namespace:
- **`install`:** Renders templates with `values.yaml` / `--set` overrides, deploys resources, and records **Revision 1**.
- **`upgrade`:** Renders updated configuration, applies changes to the cluster (`--atomic` auto-recovers on failure), marks Revision 1 `superseded`, and records **Revision 2**.
- **`rollback`:** Restores the manifest and values snapshot of a previous revision (such as Revision 1) and creates a **new monotonically increasing revision number (Revision 3)** with a rollback description, preserving historical revisions for auditability rather than overwriting Revision 1.
- **`uninstall`:** Removes all Kubernetes resources managed by the release and cleans up the release history.
