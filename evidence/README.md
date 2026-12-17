# Evidence Folder

Each `labN/` folder contains real logs captured during execution on this machine. No screenshot or result in this repository is fake.

## Saved logs

| Folder | Files |
| :--- | :--- |
| `lab1/` | `verify-lab1.log`, `app-functional-test.log` |
| `lab2/` | `verify-lab2.log`, `deploy-vm.log`, `vm-evidence.log` |
| `lab3/` | `verify-lab3-live.log`, `verify-lab3.log`, `terraform-plan.log`, `terraform-apply.log`, `terraform-idempotency*.log`, `terraform-label-change-*.log`, `terraform-outputs.json` |
| `lab4/` | `verify-lab4.log`, `k8s-resources.log`, `app-functional-test.log` |
| `lab5/` | `verify-lab5.log`, `helm-lifecycle.log` |
| `lab6/` | `verify-lab6.log`, `monitoring-targets-and-rules.log`, `traffic-and-metrics.log`, `incident-simulation.log`, `grafana-dashboard.log` |
| root | `final-verify.log` (full-suite run), `../report.json`, `../junit.xml` |

## Manual screenshots to capture (no browser automation was used)

Automatic screenshots were not captured. Take these from the running local services. Keep the terminal visible with the command and its output.

### Lab 1
1. Terminal: `docker compose ps` showing frontend/backend/postgres/redis up and healthy.
2. Terminal: `docker network inspect repo_app-net` showing the four containers attached.
3. Terminal: `curl -i http://127.0.0.1/` showing `Server: nginx` and HTTP 200 (or open http://127.0.0.1/ in a browser showing the TaskFlow login page with the "v1.0.0" badge).
4. Terminal: `curl http://127.0.0.1/health` showing ok for postgres and redis.
5. Optional: `docker exec ssed-frontend nginx -T` showing the four proxy headers.

### Lab 2
1. Terminal: `docker ps --filter name=local-registry` and `curl http://localhost:5000/v2/_catalog`.
2. VirtualBox Manager showing `ssed-lab2-vm` running.
3. Browser: http://192.168.56.150/ showing TaskFlow.
4. Terminal: `ssh -i ~/.ssh/ssed_vm_key ubuntu@192.168.56.150 "docker ps"` showing taskflow containers with `192.168.56.1:5000/...` images and only port 80 published.
5. Optional: on VM `sudo ufw status` showing only OpenSSH and 80/tcp allowed.

### Lab 3
1. Terminal: `terraform -chdir=./terraform output` (from a live apply) showing `app_url`.
2. Terminal: `terraform -chdir=./terraform plan -detailed-exitcode; echo $?` showing 0.
3. Terminal: `cat terraform/destroy.log` showing `Destroy complete! Resources: 5 destroyed.`
4. `evidence/lab3/verify-lab3-live.log` summary (6/6 PASS).

### Lab 4
1. Terminal: `kubectl get nodes` and `kubectl get pods -o wide` showing 3 frontend pods Running/Ready.
2. Terminal: `kubectl get svc ssed-frontend-svc ssed-backend-svc` (NodePort and ClusterIP) and `kubectl get endpoints`.
3. Terminal: delete one frontend pod (`kubectl delete pod <name>`), then `kubectl get pods -w` showing a new pod appears. The verify log `evidence/lab4/verify-lab4.log` (TC4.6) also records this.
4. Browser via `kubectl port-forward svc/ssed-frontend-svc 8081:80` then http://127.0.0.1:8081/ (TaskFlow UI).

### Lab 5
1. Terminal: `helm history ssed-release` with Revision 1 (Install complete), Revision 2 (Upgrade complete), Revision 3 (Rollback to 1) - copy from `evidence/lab5/helm-lifecycle.log`.
2. Browser or curl via port-forward: TaskFlow UI showing the version badge `v1.0.0` for revision 3 and `v2.0.0` for revision 2 (the bundle text is recorded in `helm-lifecycle.log`).
3. Terminal: `helm list` empty and `kubectl get deploy,svc | grep ssed-release` empty after uninstall.

### Lab 6
1. Browser: http://127.0.0.1:9090/targets showing all four targets UP.
2. Browser: http://127.0.0.1:9090/alerts showing rules.
3. Browser: http://127.0.0.1:3000 (admin/admin) -> Dashboards -> TaskFlow -> `TaskFlow Overview` with the 5 panels and graphs.
4. Browser: http://127.0.0.1:9090/alerts after `docker stop ssed-backend` showing `BackendServiceDown` FIRING (same as `evidence/lab6/incident-simulation.log`).
5. Browser or curl: Grafana datasource settings showing Prometheus data source with a green health check.

### Final
1. Terminal summary of `./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v` (same as `evidence/final-verify.log`).
2. `report.json` summary: passed / failed / skipped / points.
