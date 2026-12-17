# Lab 6 — 2026-12-17 — 17/17

1. Checked Docker, available RAM (~1 GiB free Windows, 5811 MiB available WSL) and ports. All four images were cached. From the root: `docker compose -f monitoring/compose.yaml up -d --pull never`. This separate project binds loopback ports 9090 (Prometheus), 3000 (Grafana), 9100 (Node Exporter) and 8085 (cAdvisor). Only Prometheus joins the existing `ssed-ese-mock_app-net`. Named volumes retain Grafana data and 24 hours of metrics.
2. `monitoring/prometheus.yml` scrapes backend:3000, node-exporter:9100 and cadvisor:8080 every 5s. Host metrics describe Docker's Linux environment. `monitoring/alerts.yml` checks one-minute p95 above 500 ms for 30s and backend scrape failure for 10s. Container `promtool check config /etc/prometheus/prometheus.yml` validated the config and both rules.
3. Under `monitoring/provisioning`, `datasources/prometheus.yml` creates the default proxy datasource and `dashboards/taskflow.yml` loads `monitoring/dashboards/taskflow.json`. Open http://127.0.0.1:3000/d/taskflow/taskflow-overview (admin/admin). All six queries returned samples via Grafana: requests/s, p95, 5xx/s, availability, CPU and memory. No requests means no latency percentile.
4. Ubuntu WSL from repository root: `git show HEAD:verify.sh | bash -s -- -c verify.env --suite lab6 --strict -v` (original LF script). Run `ssed-verify-20261217-111754`: **5 passed, 0 failed, 0 skipped; 17/17**. TC6.1 three UP targets 3/3; TC6.2 723 matching series 3/3; TC6.3 two rules 4/4; TC6.4 healthy Grafana and taskflow-prom 3/3; TC6.5 six panels and expressions 4/4.
5. Separate live test (default REQUIRE_FIRING_ALERT=false): paused taskflow-backend for ~30s and unpaused in finally. Prometheus `/api/v1/alerts` showed TaskFlowDown pending then firing, then no active alerts. Grafana availability query at 5s intervals showed 1 → six zeros → 1. Nginx `/health` returned ok for TaskFlow, PostgreSQL and Redis.

## Written answers

Prometheus collects and stores time series, runs PromQL and evaluates alerts. Grafana queries those series and displays trends. A sustained p95 increase signals slow requests; 5xx rates reveal intermittent server errors and failed scrapes flag lost reachability. Comparing throughput, CPU and memory over the same interval helps diagnose resource pressure. In production, Alertmanager can group firing alerts and notify responders; this lab verifies alert states in Prometheus.

# Lab 5 — 2026-12-17 — 18/18

Reused Windows Helm 4.3.3, Minikube `ssed4`, cached v1 and the Lab 4 backend. Windows had about 1.9 GiB free. Host ports 80, 5000 and 18080 and NodePort 30080 were occupied. The chart uses ClusterIP and a namespace-local `backend` DNS alias to the existing API. Use a fresh namespace per release. `/health` returned ok for the app, PostgreSQL and Redis.

Added a visible banner in `frontend/index.html`. Built with cached dependencies, pushed and imported into containerd (PowerShell):

```powershell
docker build -t localhost:5000/ssed-frontend:2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
cmd /c "docker save localhost:5000/ssed-frontend:2.0.0 | docker exec -i ssed4 ctr -n k8s.io images import -"
```

Manual lifecycle and written answer: `helm install` rendered the chart and recorded Revision 1 (v1). `helm upgrade` applied `--set image.tag=2.0.0` as Revision 2. The live HTML showed the banner, treated as a simulated regression. After inspecting `helm history`, `helm rollback ssed-release 1 -n lab5 --wait` reapplied Revision 1 as a new Revision 3, preserving both earlier records. All three Pods ran v1 and the banner disappeared. `helm uninstall ssed-release -n lab5 --wait` removed the release and its history; `kubectl get deploy,pods,svc -n lab5` returned no resources.

Original LF verifier from Ubuntu WSL, using Windows Helm and the same cluster:

```bash
export KUBECONFIG=$(mktemp)
trap 'rm -f "$KUBECONFIG"' EXIT
kubectl.exe config view --minify --flatten --raw > "$KUBECONFIG"
helm() { helm.exe "$@"; }
export -f helm
git show HEAD:verify.sh | bash -s -- -c verify.env --suite lab5 --allow-destructive --strict -v
```

Run `ssed-verify-20261217-111310`: **6 passed, 0 failed, 0 skipped; 18/18**. TC5.1 strict lint 2/2, TC5.2 dynamic overrides 4/4, TC5.3 install 3/3, TC5.4 atomic upgrade 3/3, TC5.5 rollback 3/3, TC5.6 uninstall with zero orphans 3/3.

# Lab 2 — 2026-12-17

1. Reviewed the README, original verifier, environment, Dockerfiles, Compose and Nginx settings. The host stack publishes only web port 80. VM deployment needs registry images instead of local builds, plus the database init SQL and runtime secrets.
2. Reused the running registry and cached frontend/backend images. Both 1.0.0 tags match their local Compose image IDs; both manifests are already available at localhost:5000.
3. Found the existing running VirtualBox Ubuntu VM under C:\SSED. Set the Lab 2 fields in verify.env from its Vagrantfile and ssh-config so checks target 192.168.56.10 as vagrant using the WSL key path.
4. Git Bash lacked a verifier prerequisite. Used running Ubuntu WSL with jq and the original committed LF script because the checkout uses CRLF. From the project root in WSL:

   `git show HEAD:verify.sh | bash -s -- -c verify.env --suite lab2`

Run ssed-verify-20261217-094400: **2 passed, 3 failed, 0 skipped; 5/12**.

| Check | Result |
|---|---|
| TC2.1 | PASS — versioned references |
| TC2.2 | PASS — both registry manifests |
| TC2.3 | FAIL — no HTTP response on port 80 (000) |
| TC2.4 | FAIL — web port unreachable; restricted ports could not be evaluated |
| TC2.5 | FAIL — SSH timeout on port 22 |

## Recovery and deployment — complete

- Both SSH paths timed out. The approved `vagrant reload` forced shutdown after graceful shutdown failed, then restored connectivity. Apache served port 80, so an intermediate HTTP pass did not establish TaskFlow health.
- Used a mode-600 copy of the Vagrant key at `~/.ssh/ssed_lab2` in WSL. Installed missing guest Docker and Compose, and granted vagrant Docker group access for the SSH audit.
- Copied `compose.lab2.yaml`, `lab2-setup.sh` and `backend/db/init.sql` into `~/ssed-lab2` on the VM. Setup enabled UFW for SSH and TCP 80, generated guest-only secrets and configured Docker to pull both 1.0.0 images from 192.168.56.1:5000. Transferred cached PostgreSQL and Redis images using docker save/load.
- Stopped Apache to release port 80; it may compete for that port after reboot. Started services from the guest project directory with `docker compose -f compose.lab2.yaml up -d --pull never`. Only Nginx publishes a port. PostgreSQL uses a named volume.
- Verified all four containers were up and `http://192.168.56.10/health` returned ok for the application, PostgreSQL and Redis.

Final original suite run `ssed-verify-20261217-103335`: **5 passed, 0 failed, 0 skipped; 12/12**. TC2.1 tags 2/2, TC2.2 manifests 3/3, TC2.3 HTTP 3/3, TC2.4 port isolation 2/2, TC2.5 SSH 2/2.

# Lab 3 — 2026-12-17 — live verification complete

`terraform/main.tf` uses existing Windows Terraform 1.17.3 and Docker Desktop. Init installed the missing kreuzwerker/docker provider (3.9.0, pinned in `.terraform.lock.hcl`). Reused cached frontend/backend 1.0.0, PostgreSQL 16 Alpine, Redis 7 Alpine and `backend/db/init.sql`.

- Reviewed initial plan: 7 additions, no changes or destroys. State tracks four containers, a dedicated bridge, a database volume and generated credentials. Keep state private: it contains secrets and is Git-ignored.
- Windows refused port 8080 during apply. Reviewed the recovery plan (only frontend creation) and applied with loopback port 18080. `terraform output` returned `http://127.0.0.1:18080`; `/health` returned `{"status":"ok","postgres":"ok","redis":"ok"}`.
- Inspected `terraform state list` and confirmed zero drift. Changed frontend restart policy from `no` to `unless-stopped`; reviewed and applied 0 additions, 1 in-place change, 0 destroys. Ran recursive formatting. Kept resources live with `TF_EXPECT_DESTROYED=false`.
- First strict run `ssed-verify-20261217-104733`: 2 passed, 4 failed (5/15). Shell quoting dropped Terraform arguments. Using WSL `--exec` preserved arguments to the installed Windows CLI. Reproduce from Ubuntu WSL Bash at the repository root:

```bash
terraform() { terraform.exe "$@"; }
export -f terraform
git show HEAD:verify.sh | bash -s -- -c verify.env --suite lab3 --strict -v
```

Final original run `ssed-verify-20261217-104759`: **6 passed, 0 failed, 0 skipped; 15/15**. TC3.1 formatting 2/2, TC3.2 secret/state audit 2/2, TC3.3 init/validation 3/3, TC3.4 HCL coverage 3/3, TC3.5 zero drift (exit 0) 3/3, TC3.6 seven state entries and endpoint 2/2.

## Mock practice answers

1. HCL describes the desired infrastructure. The Docker provider reads and changes Docker objects through its API. State maps Terraform addresses to actual object IDs so Terraform can compare the refreshed infrastructure with the configuration and propose only necessary changes.
 2. `init` prepares the backend and providers. `plan` previews changes without applying them. `apply` executes changes in dependency order and records state. `destroy` removes managed resources in reverse dependency order and updates state. Teardown was not run; the live suite checks idempotency instead.

# Lab 4 — 2026-12-17 — 20/20

Checked running services and RAM (2.46 GiB free on Windows). Started Minikube profile `ssed4` with Docker, containerd, 2 CPUs and 2048 MiB. Streamed both cached localhost:5000 TaskFlow 1.0.0 images, postgres:16-alpine and redis:7-alpine from Docker into node containerd using `docker save` and `ctr -n k8s.io images import -`.

Fresh cluster prerequisites (PowerShell, default namespace, after loading images):

```powershell
kubectl create configmap ssed-init --from-file=backend/db/init.sql
kubectl create secret generic ssed-auth --from-literal=POSTGRES_PASSWORD=$([guid]::NewGuid().ToString('N')) --from-literal=JWT_SECRET=$([guid]::NewGuid().ToString('N'))
kubectl apply -f ./k8s
```

`k8s/taskflow.yaml` uses three Nginx replicas and a single backend Pod sharing localhost with Redis and PostgreSQL (persistent claim). The `backend` DNS alias routes the published Nginx configuration to `ssed-backend-svc`. All four Pods were Running and Ready. Manually deleted `ssed-frontend-84d95d8f7-2rjlp`; `ssed-frontend-84d95d8f7-7fl5k` restored 3/3. NodePort 30080 `/health` from inside the node returned `{"status":"ok","postgres":"ok","redis":"ok"}`. For Windows access run `kubectl port-forward svc/ssed-frontend-svc 8081:80` and open http://localhost:8081.

Original LF verifier in Ubuntu WSL with Windows context ssed4:

```bash
export KUBECONFIG=$(mktemp)
trap 'rm -f "$KUBECONFIG"' EXIT
kubectl.exe config view --minify --flatten --raw > "$KUBECONFIG"
git show HEAD:verify.sh | bash -s -- -c verify.env --suite lab4 --allow-destructive --strict -v
```

Run `ssed-verify-20261217-110145`: **7 passed, 0 failed, 0 skipped; 20/20**. TC4.1 structure 2/2, TC4.2 server dry-run 2/2, TC4.3 rollout 3/3, TC4.4 readiness 3/3, TC4.5 three endpoints and Service types 3/3, TC4.6 replacement UID and recovery in 5 seconds 4/4, TC4.7 live HTTP via port-forward 3/3.

## Written answer

`apiVersion` selects the API group/version and schema; `kind` identifies the resource type. `metadata` carries identity and labels; `spec` describes desired state. Deployment `replicas` sets the desired Pod count, `selector` identifies Pods by label, and `template` defines metadata and container settings for new Pods. A Service `selector` matches destination Pods. Its `type` sets exposure (ClusterIP inside the cluster, NodePort also via a node port), `port` is the Service listening port and `targetPort` is the destination port on the Pod.

# Lab 1 - Final Verification

- Passed: 8
- Failed: 1
- Skipped: 0
- Score: 17/18
- TC1.7 failed because host port 3000 was open.
- Suspected cause: Grafana running on port 3000.

# Overall Mock Assessment

Lab 1: 17/18
Lab 2: 12/12
Lab 3: 15/15
Lab 4: 20/20
Lab 5: 18/18
Lab 6: 17/17

Total recorded score: 99/100
Passed: 37
Failed: 1
Skipped: 0

