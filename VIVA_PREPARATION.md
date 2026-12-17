# Viva Preparation Guide — SSED-ESE-Mock (`TaskFlow`)

## 1. Architecture Quick Summary
TaskFlow is a 4-tier containerized web application:
1. **Reverse Proxy / Static UI (`frontend`)**: React 18 + Vite 5 SPA served by Nginx (`1.27-alpine`) on port `80`, proxying `/api/` and `/health` to the backend.
2. **REST API (`backend`)**: Node.js 22 + Express (`src/app.js`, `src/server.js`) on internal port `3000`. Uses `bcryptjs` + `jsonwebtoken` (`8h` JWT), exposes `GET /health` (checks PG + Redis) and `GET /metrics` (Prometheus text exposition).
3. **Primary Database (`postgres`)**: PostgreSQL `16-alpine` initialized with `backend/db/init.sql` (`users` and `tasks` tables).
4. **Read Cache (`redis`)**: Redis `7-alpine` caching `GET /api/tasks` per user (`tasks:user:<id>`, TTL 30s) and invalidated on `POST`/`PATCH`/`DELETE`.

---

## 2. Key Commands Cheat Sheet (All 6 Labs)

| Lab | Essential Commands |
| :--- | :--- |
| **Lab 1 (Compose & Nginx)** | `docker compose up -d --build`, `docker compose ps`, `docker network inspect taskflow-app-net`, `docker compose exec frontend nginx -t`, `curl -i http://127.0.0.1/health` |
| **Lab 2 (Registry & VM)** | `docker run -d -p 5000:5000 --name local-registry registry:2`, `docker tag/push localhost:5000/ssed-frontend:1.0.0`, `vagrant up`, `ssh -i ~/.ssh/taskflow_vm_ed25519 ubuntu@192.168.56.50 "sudo ufw status && docker ps"` |
| **Lab 3 (Terraform)** | `terraform -chdir=./terraform fmt -check -recursive`, `terraform init`, `terraform validate`, `terraform plan -detailed-exitcode`, `terraform apply`, `terraform state list`, `terraform destroy` |
| **Lab 4 (Kubernetes)** | `kind create cluster --name taskflow --config kind-config.yaml`, `kind load docker-image ... --name taskflow`, `kubectl apply -f ./k8s`, `kubectl get pods,svc,ep`, `kubectl delete pod <pod>`, `kubectl port-forward svc/ssed-frontend-svc 8081:80` |
| **Lab 5 (Helm)** | `helm lint --strict ./helm/ssed-makeup`, `helm template ... --set image.tag=...`, `helm install ssed-release ./helm/ssed-makeup --wait`, `helm upgrade ... --set image.tag=2.0.0 --atomic`, `helm history ssed-release`, `helm rollback ssed-release 1`, `helm uninstall ssed-release` |
| **Lab 6 (Observability)** | `docker compose -f monitoring/docker-compose.yml up -d`, `curl http://127.0.0.1:9090/api/v1/targets`, `curl http://127.0.0.1:9090/api/v1/rules?type=alert`, `curl -u admin:admin http://127.0.0.1:3000/api/datasources`, `ab -n 500 -c 10 http://127.0.0.1/health` |

---

## 3. High-Probability Viva Questions & Concise Answers

1. **Why do we use `npm install` instead of `npm ci` in the Dockerfiles?**
   - `SSED-ESE-Mock` intentionally omits `package-lock.json` in `backend/` and `frontend/`. `npm ci` requires an existing lockfile and fails without one, whereas `npm install` resolves and installs dependencies directly from `package.json`.
2. **Why is backend port `3000` not published in `docker-compose.yml` or the Lab 2 VM?**
   - Security isolation (defense in depth). All external client traffic must traverse Nginx on port `80`. Moreover, Docker `iptables` NAT rules bypass `ufw` for published ports (`-p`), so omitting `-p 3000:3000` is essential for `TC1.7` and `TC2.4`. Also, host port `3000` is reserved for Grafana in Lab 6.
3. **How does `frontend` reach `backend` without hardcoded IPs in Lab 1 vs Lab 4?**
   - In Lab 1 (Docker Compose), Docker's embedded DNS on the user-defined bridge network (`taskflow-app-net`) resolves `backend` -> backend container IP. In Lab 4 (Kubernetes), CoreDNS resolves `ssed-backend-svc` -> ClusterIP of the backend Service, which load-balances across backend Pod endpoints.
4. **Why did we mount a custom `nginx.conf` ConfigMap in Lab 4 and Lab 5?**
   - The Lab 1 `frontend/nginx.conf` proxies to `http://backend:3000`, whereas Lab 4's Kubernetes backend Service is named `ssed-backend-svc` (and Helm's is `<release>-backend`). Mounting `default.conf` via ConfigMap adapts Nginx upstream routing cleanly without rebuilding separate images per namespace.
5. **What happens in Docker Desktop + WSL2 when `localhost:5000` is accessed from a VirtualBox VM?**
   - Inside the VM, `localhost:5000` refers to the VM's own loopback interface, not the Windows host. The VM connects to the host registry via the VirtualBox Host-Only adapter (`192.168.56.1:5000`) and configures `"insecure-registries": ["192.168.56.1:5000"]` in `/etc/docker/daemon.json`.
6. **Why does `terraform plan -detailed-exitcode` return `0`, `1`, or `2`?**
   - `0` = success with zero changes (idempotent, no drift); `1` = error; `2` = success with pending diff (changes/drift detected).
7. **Why do we set `imagePullPolicy: IfNotPresent` in Lab 4 and Lab 5?**
   - Images loaded directly into Kind (`kind load docker-image`) or Minikube exist in the node's local containerd store, not in an external internet registry. `IfNotPresent` prevents `kubelet` from failing while trying to pull `localhost:5000/...` from inside the Kind node container.
8. **What does `--atomic` do in `helm upgrade`?**
   - If the new revision's Pods fail readiness checks or exceed `--timeout`, Helm automatically rolls back to the previous working revision, preventing broken partial deployments.
9. **Why is a Helm rollback recorded as Revision 3 instead of reverting to Revision 1?**
   - Helm treats release history as an immutable append-only audit log. Rolling back to Revision 1 creates a new Revision 3 containing Revision 1's state.
10. **How does `histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket[1m])) by (le))` work?**
    - `rate(...[1m])` computes per-second counter increases across histogram `le` buckets, `sum(...) by (le)` aggregates buckets across routes/instances, and `histogram_quantile(0.95, ...)` interpolates the 95th percentile latency in seconds.
