# TaskFlow (SSED-ESE-Mock) - Progress and Handoff

Last updated: 2026-12-17 18:15 IST

## Paths and tools

- Working repo (git clone of fork): `C:\Users\HP\Desktop\MOCKSSED\repo`
  - Remote: `origin` = https://github.com/Sunny6ara/SSED-ESE-Mock.git (branch `main`)
  - Git identity configured locally: sunny6ara <sunny6ara@gmail.com>
  - Upstream repo is NOT touched and no PR is created.
- Downloaded CLI tools: `C:\Users\HP\Desktop\MOCKSSED\tools` (jq.exe, helm.exe, terraform.exe 1.9.8, minikube.exe 1.39.0, promtool.exe 2.55.1, hey.exe is INVALID/9 bytes).
  - Always run: `export PATH="/c/Users/HP/Desktop/MOCKSSED/tools:$PATH"`
  - Minikube home: `export MINIKUBE_HOME='D:\MOCKSSED\minikube'`
- Large assets on D:: `D:\MOCKSSED\vm-assets` (noble.ova, seed.iso, seed/) and `D:\MOCKSSED\vms\ssed-lab2-vm` (Ubuntu VM, 20 GB VMDK), `D:\MOCKSSED\minikube`.
- Disk: C: ~24 GB free, D: ~82 GB free. Keep C: >= 15 GB free.
- Original files `verify.sh` and `README.md` are UNCHANGED. `verify.env` was edited with real Lab 2 values (VM_PUBLIC_IP/VM_SSH_KEY) and `TF_EXPECT_DESTROYED=true`.
- Unpacked attachment copy at `C:\Users\HP\Desktop\MOCKSSED\SSED-ESE-Mock-main` (reference only, not the git repo).

## Lab status

| Lab | Status | Verify result | Commit | Pushed |
| :--- | :--- | :--- | :--- | :--- |
| Lab 1 - Compose + Nginx | DONE | 9/9 PASS (`evidence/lab1/verify-lab1.log`) | a500478 | YES (pushed to origin/main) |
| Lab 2 - Registry + VirtualBox VM | DONE | 5/5 PASS (`evidence/lab2/verify-lab2.log`) | 63910ea | no |
| Lab 3 - Terraform | DONE | live 6/6 PASS; after destroy 5 PASS + 1 SKIP (TC3.5 by design) | 9d1d35e | no |
| Lab 4 - Kubernetes | DONE | 7/7 PASS incl. self-healing (`evidence/lab4/verify-lab4.log`) | 5dc5f6e | no |
| Lab 5 - Helm | DONE | 6/6 PASS (`evidence/lab5/verify-lab5.log`) | pending commit | no |
| Lab 6 - Monitoring | DONE | 5/5 PASS (`evidence/lab6/verify-lab6.log`) | pending commit | no |
| Docs/evidence | NOT STARTED | - | - | no |
| Final `--suite all` + report.json/junit.xml | NOT STARTED | - | - | no |

## Running services right now

- Docker Desktop (Docker 29.7.2). Existing unrelated containers kept: `mse-2-ssed-evening-frontend-1` (port 8080) + its postgres/redis.
- IMPORTANT: existing unrelated container `mse-2-ssed-evening-backend-1` (project `C:\Users\HP\Desktop\MSE-2-SSED-Evening`) was STOPPED (not deleted) earlier to free host port 3000 (needed by Lab 1 TC1.7 and Lab 6 Grafana). User was told. Do not modify it further; ask before restoring. Restore command: `docker start mse-2-ssed-evening-backend-1` (will re-occupy port 3000).
- `local-registry` on `localhost:5000` with images: `ssed-frontend:1.0.0`, `ssed-frontend:2.0.0`, `ssed-backend:1.0.0`, `ssed-postgres:16-alpine`, `ssed-redis:7-alpine`.
- Lab 1 compose stack (from `repo/`): `ssed-frontend` (port 80), `ssed-backend`, `ssed-postgres`, `ssed-redis`, network `repo_app-net`. App: http://127.0.0.1/ .
- Lab 2 VirtualBox VM `ssed-lab2-vm` running: IP 192.168.56.150, user `ubuntu`, key `C:\Users\HP\.ssh\ssed_vm_key` (use `/c/Users/HP/.ssh/ssed_vm_key` in Git Bash). App on http://192.168.56.150/ (containers taskflow-frontend/backend/postgres/redis, only port 80 + 22 open). VBoxManage: `/c/Program Files/Oracle/VirtualBox/VBoxManage.exe`.
- Minikube running (docker driver, v1.37.0, `MINIKUBE_HOME='D:\MOCKSSED\minikube'`). Images loaded: localhost:5000/ssed-frontend:1.0.0 and 2.0.0, localhost:5000/ssed-backend:1.0.0, postgres:16-alpine, redis:7-alpine.
- Lab 4 K8s resources in namespace default: deployments ssed-postgres, ssed-redis, ssed-backend, ssed-frontend (3/3); services ssed-frontend-svc (NodePort 30080), ssed-backend-svc (ClusterIP 3000), ssed-postgres-svc, ssed-redis-svc.
- Lab 5 Helm release `ssed-release` in default namespace is STILL INSTALLED at REVISION 3 (image 1.0.0). It must be uninstalled next (step below).
- WSL2 Ubuntu was tried for Lab 2 and rejected by user. docker.io, docker-compose-v2, openssh-server, ufw, genisoimage remain installed in WSL Ubuntu; its /home/hp/taskflow files remain. No WSL containers running. WSL not used by any lab.

## Repo files created (by lab)

- Lab 1: `backend/Dockerfile`, `frontend/Dockerfile` (multi-stage, ARG VITE_APP_VERSION, nginx template envsubst BACKEND_HOST), `frontend/nginx.conf` (template with 4 forwarding headers), `docker-compose.yml` (frontend port 80, backend no ports, app-net bridge, healthchecks, depends_on), `frontend/src/main.jsx` + `style.css` (added version badge), `.env` local (gitignored).
- Lab 2: `vm/cloud-init/{user-data,network-config,meta-data}`, `vm/create-vm.sh`, `vm/deploy-vm.sh`, `vm/docker-compose.vm.yml`, `vm/deploy.env`.
- Lab 3: `terraform/{main.tf,variables.tf,outputs.tf,.terraform.lock.hcl,destroy.log}`. Provider kreuzwerker/docker, host `npipe:////./pipe/dockerDesktopLinuxEngine`, network `ssed-tf-net`, containers `ssed-tf-{postgres,redis,backend,frontend}`, frontend on host port 8090, output `app_url`. Destroyed; `TF_EXPECT_DESTROYED=true` in verify.env. `.gitignore` already has `.terraform/`, `*.tfstate`.
- Lab 4: `k8s/01-secret.yaml`, `02-configmap-db-init.yaml`, `03-postgres.yaml`, `04-redis.yaml`, `05-backend.yaml`, `06-frontend.yaml`.
- Lab 5: `helm/ssed-makeup/{Chart.yaml,values.yaml,.helmignore,templates/_helpers.tpl,secret.yaml,configmap-db-init.yaml,postgres.yaml,redis.yaml,backend.yaml,frontend.yaml}`. `helm lint --strict` PASS. Resource names are `<release>-frontend`, `<release>-frontend-svc`, etc. (release-prefixed, no namespace hardcoded). Only frontend has `image.repository/tag`, `replicaCount`, `service.port`; backend image tag is separate at `backend.image.tag` (1.0.0).
- Lab 6 (written, NOT tested yet): `monitoring/prometheus.yml`, `monitoring/alerts.yml`, `monitoring/docker-compose.yml`, `monitoring/grafana/provisioning/datasources/datasource.yml`, `monitoring/grafana/provisioning/dashboards/dashboard.yml`, `monitoring/grafana/dashboards/taskflow-dashboard.json` (5 panels). Uses external network `repo_app-net`; ports prometheus 9090, grafana 3000, node-exporter 9100, cadvisor 8085->8080.

## Exact next steps

### A. Finish Lab 5

1. Uninstall the manual release:
   `cd /c/Users/HP/Desktop/MOCKSSED/repo && export PATH="/c/Users/HP/Desktop/MOCKSSED/tools:$PATH"`
   `helm uninstall ssed-release --wait`
   Append the uninstall + `helm list` + orphan check to `evidence/lab5/helm-lifecycle.log`.
   (Note: `evidence/lab5/helm-lifecycle.log` already has: install rev1 image 1.0.0 + bundle "1.0.0"; upgrade rev2 image 2.0.0; rollback rev3 "Rollback to 1" image 1.0.0; rev3 live UI bundle "1.0.0"; v2.0.0 image bundle "2.0.0". The STEP 4 uninstall section was NOT appended yet.)
2. Run verification (destructive needed for sandbox lifecycle tests):
   `./verify.sh -c verify.env --suite lab5 --allow-destructive -v > evidence/lab5/verify-lab5.log 2>&1; echo $?`
   Expect 6/6 PASS (TC5.3-5.6 create a temp namespace `ssed-helm-*` and need `--allow-destructive`; `jq`, `helm`, `kubectl` must be on PATH).
3. Commit: `git add helm evidence/lab5 PROGRESS.md && git commit -m "Lab 5: ..."`.

### B. Lab 6 (monitoring)

1. Make sure port 3000 is free (it is, because mse backend is stopped). Start stack:
   `docker compose -f monitoring/docker-compose.yml up -d` (from repo root; app-net is `repo_app-net`).
   Check `docker ps` for ssed-prometheus, ssed-grafana, ssed-node-exporter, ssed-cadvisor.
   If `gcr.io/cadvisor/cadvisor:v0.49.1` cannot be pulled, retry (Docker Hub/gcr pulls sometimes fail once with "server gave HTTP response to HTTPS client"), or leave cadvisor down (still 3 UP targets: prometheus, backend, node-exporter; min 2 required).
2. Validate config/rules: `docker exec ssed-prometheus promtool check config /etc/prometheus/prometheus.yml` and `promtool check rules /etc/prometheus/alerts.yml`. Save output to `evidence/lab6/`.
3. Check targets: `curl -s http://127.0.0.1:9090/api/v1/targets | jq ...` — need >=2 UP including job `backend` (scrapes backend:3000/metrics through repo_app-net). Note: backend has metrics only for requests handled since container start; Lab 1 traffic generated some already.
4. Generate traffic so metrics exist:
   - Frontend: `hey -z 10s -c 5 http://127.0.0.1/api/auth/login` is tricky (needs POST); simpler: loop `curl http://127.0.0.1/health` and `/api/tasks` (401 still counts in http_requests_total? metrics middleware records all routes, yes).
   - hey.exe is broken; use a bash loop or curl in a loop for ~15s, or `docker run --rm --network repo_app-net willfarrell/autocannon`? Simplest: `for i in $(seq 1 200); do curl -s -o /dev/null http://127.0.0.1/health; curl -s -o /dev/null http://127.0.0.1/api/tasks; done`.
   - Save Prometheus query results for `http_requests_total` and `http_request_duration_seconds` to evidence.
5. Incident simulation: `docker stop ssed-backend` -> wait 20-30s -> `curl -s http://127.0.0.1:9090/api/v1/alerts` shows BackendServiceDown pending/firing; also capture `/api/v1/rules`. Save to `evidence/lab6/incident-alert.log`. Then `docker compose start backend` (from repo root, `docker compose start backend`), wait until healthy, confirm app + `/health` OK, confirm alert resolves. Optionally set `REQUIRE_FIRING_ALERT=true` in verify.env during incident test (keep default false in final run; README says set true only during live incident grading).
6. Verify Grafana datasource health manually and dashboard: `curl -s -u admin:admin http://127.0.0.1:3000/api/datasources` and `/api/search?type=dash-db`.
7. Run `./verify.sh -c verify.env --suite lab6 -v > evidence/lab6/verify-lab6.log 2>&1`.
   Expect 5/5 PASS. If TC6.4 fails, check Grafana admin creds (admin/admin) and datasource uid `prometheus`.
8. Save grafana dashboard screenshot if possible (no browser automation tool used so far; write manual screenshot instructions in docs). Commit `monitoring evidence/lab6 PROGRESS.md`.

### C. Final verification, docs, push

1. Run final:
   `./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v > evidence/final-verify.log 2>&1`
   Check summary. Expected possible SKIP: TC3.5 (because TF_EXPECT_DESTROYED=true, by design). All other 37 should PASS (total 38 cases).
   Note: before final run, ensure Lab 1 containers up, VM up, Minikube up with Lab 4 pods ready, Helm release `ssed-release` uninstalled (or it does not matter for sandbox namespace, but uninstall keeps cluster clean), monitoring up and backend healthy.
2. Create `docs/` files: full README-style project documentation, lab-wise steps, commands, written question answers (Q&A from README for Labs 1-6), architecture diagrams (text/mermaid), troubleshooting, viva Q&A, execution guide.
3. `evidence/` dirs lab1..lab6 exist with logs; add manual screenshot instructions (no fake screenshots).
4. Update PROGRESS.md, commit everything (`docs`, `monitoring`, `report.json`, `junit.xml` — note `.gitignore` currently ignores `report.json` and `junit.xml`; check whether to force-add or keep ignored; user requested actual report.json/junit.xml generated, likely keep them in workspace; can `git add -f` if wanted for submission).
5. Ask user for approval before `git push origin main` (only Lab 1 commit is pushed now; no force-push; no PR to upstream).
6. Report final PASS/FAIL/SKIP summary, URLs, manual actions.

## Known issues / gotchas

- `verify.sh` timeout per test is 90s; Docker commands on this machine are sometimes slow (10-30s), but Lab 1/2/4 passed.
- Docker Hub pulls occasionally fail with `http: server gave HTTP response to HTTPS client`; retry works. VM pulls everything from host registry `192.168.56.1:5000`, not Docker Hub.
- VirtualBox VM only: cloud-init installs docker.io/docker-compose-v2 from Ubuntu repos (internet via NAT). VM NAT IP is 10.0.2.15; host-only IP 192.168.56.150. Host-only gateway 192.168.56.1.
- SSH to VM sometimes says "banner exchange" timeout when VM is busy; retry works.
- Git lock issue happened once (`.git/packed-refs.lock` from a timed-out git command); removed. Avoid long git/network commands in one tool call; tool timeouts around 30-295s.
- Do not run commands containing `sudo` in the terminal tool (it is refused by the tool guard).
- `kubectl port-forward` background processes on Windows leak; kill with PowerShell: `Get-Process kubectl -ErrorAction SilentlyContinue | Stop-Process -Force` (only do this for our own port-forwards; check first).
- `evidence/lab4/app-functional-test.log` was corrected after commit amend; commit 5dc5f6e is the current Lab 4 commit.
- Lab 2 `verify.env` values: `VM_PUBLIC_IP="192.168.56.150"`, `VM_SSH_KEY="/c/Users/HP/.ssh/ssed_vm_key"`, `VM_SSH_USER="ubuntu"`.
- Lab 3: `terraform destroy` was run; `terraform/destroy.log` committed; state empty; `.terraform/` and state files ignored by `.gitignore`.
- User instruction: ask before stopping/modifying unrelated containers or storage migration; do not delete existing Docker images/volumes/VMs/personal files; keep C: free >=15 GB; new large files go to D:.
