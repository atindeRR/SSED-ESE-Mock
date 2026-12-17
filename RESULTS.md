# TaskFlow · Local execution record

The strict all-suite run on 17 December 2026 scored **59/100**. It recorded 23 passes, 6 failures and 9 skips. The supplied verifier was used without changing the checks. Live destructive tests were omitted because there was no working Kubernetes cluster.

| Lab | Evidence and limitations |
|---|---|
| 1 | UI served on port 80, health returned ok for PostgreSQL and Redis. Nginx syntax, forwarding and DNS passed. TC1.7 saw another project's mse-2-ssed-evening-backend-1 publishing host port 3000. docker port taskflow-backend-1 returned no mapping. |
| 2 | Frontend 1.0.0 and 2.0.0 and backend 1.0.0 pushed to the loopback registry. No Multipass VM available. VM, SSH and firewall steps remain untested. |
| 3 | Port 8080 was occupied. Retried on 18088, confirmed zero drift, changed a label and destroyed two resources. TC3.5 skipped after teardown. See terraform-run.txt and terraform/destroy.log. |
| 4 | Manifest structure passed. Five cluster checks failed and pod deletion was skipped. Docker storage was on C: with about 1.2 GB remaining, insufficient for Kind. |
| 5 | Strict lint and all three override checks passed. Install, upgrade, rollback and uninstall need the cluster. |
| 6 | Five checks passed. Grafana uses port 3002. The dashboard shows a traffic spike and availability drop. BackendDown fired and /health recovered after restart. |

See LAB.md for answers and reproduction commands. The evidence folder contains the live browser captures, alert response and grading reports. No screenshots are claimed for unexecuted steps.
