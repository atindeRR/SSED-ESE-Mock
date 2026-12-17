# AI316B · TaskFlow verification

**100/100** · 38 passed · 0 failed · 0 skipped

Run ssed-verify-20261217-133142 on 2026-12-17T13:34:48+0530. See [JSON](evidence/report.json), [JUnit](evidence/junit.xml) and [console output](evidence/strict.txt).

    bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml

The verifier matches the upstream Git blob 4f8b1ceec9b17f19294e77244096ef26fea29ab5. The run used Git Bash with normal path conversion and the dedicated kind-taskflow context. The unrelated project using host port 3000 was briefly stopped for the isolation check and returned to healthy status. It will conflict again if left running during grading.

| Lab | Observed result |
|---|---|
| 1 | Nginx served TaskFlow at http://127.0.0.1. PostgreSQL and Redis were healthy. The API has no host port mapping. |
| 2 | Ubuntu 24.04 on VirtualBox pulled the two application images through an SSH tunnel to the host registry. Only SSH and web traffic are allowed. [VM evidence](evidence/vm.txt) · [UI](evidence/vm.png) |
| 3 | Both managed resources were live during grading. The unchanged plan returned zero drift. The two resources were then destroyed and verify.env returned to teardown mode. A rerun after teardown skips TC3.5. [Destroy log](terraform/destroy.log) |
| 4 | Three frontend replicas, internal API, PostgreSQL and Redis reached Ready. Deleting a pod triggered replacement with a new UID. The HTTP test passed. [Pods and services](evidence/kubernetes.txt) · [UI](evidence/kubernetes.png) |
| 5 | Revision 1 served v1.0.0, revision 2 served v2.0.0 and revision 3 served v1.0.0. Uninstall left no workload or service in the release namespace. [Release history](evidence/helm.txt) |
| 6 | Prometheus, Grafana, alerts and all six panels passed. [Dashboard](evidence/dashboard.png) and [firing incident](evidence/incident.json) are from the original outage simulation. |

## Storage and preservation

Docker Desktop uses D:\docker\DockerDesktopWSL\disk\docker_data.vhdx. The VM disk, Kind tool and kubeconfig are in D:\TaskFlowLab. The project checkout remains in the original workspace. The Docker engine restarted during setup. The new VM also required a restart with one virtual CPU after a guest kernel panic. Both recovered before grading.

The [inventory check](evidence/docker-check.txt) compares the first post-migration snapshot with the recovered engine. All 19 original container IDs and names, 36 image IDs and tags, and 18 volume names remained present. The database contained the users and tasks tables and the registry served both repositories. There was no full pre-migration manifest or checksum set for a byte-level comparison.
