# TaskFlow DevOps Labs: Steps, Completion, and Answers

This repository contains six DevOps labs. The completed setup was run on Windows with WSL2 Ubuntu 24.04, Docker Desktop, Minikube, Terraform, Helm, kubectl, curl, and jq. A separate Docker Engine inside WSL provides the Lab 2 VM simulation. Other projects already occupied common host ports, so TaskFlow uses dedicated ports.

## Lab steps and status

1. **Compose and Nginx — verified.** Run `./scripts/init-env.ps1` in PowerShell to create ignored local credentials. Then run `docker compose config` and `docker compose up -d --build`. Inspect `docker compose ps`, `docker compose logs`, `http://localhost:18080/`, and `http://localhost:18080/health`. Nginx serves the React UI and proxies `/api/` and `/health` to the backend. Postgres, Redis, and backend stay on the explicit `app-net` bridge with no published ports. Prometheus, Grafana, Node Exporter, and cAdvisor also start with Compose.

2. **Registry and VM — verified.** `./scripts/start-registry.ps1` starts the Docker Desktop registry on `localhost:5001`. Build images with `./scripts/build-images.ps1 -Tag 1.0.0` and `-Tag 2.0.0`; push `localhost:5001/ssed-frontend:<tag>` and `localhost:5001/ssed-backend:<tag>`. `scripts/deploy-vm.sh <registry-address> <tag>` deploys the app to the Ubuntu 24.04 WSL2 VM simulation with Docker Engine, port 80, SSH, and UFW. This machine uses VM IP `172.20.77.135`; its registry path is `172.20.64.1:5001`. WSL's own registry mirror is on port 5002 for verifier checks. The verifier confirms SSH, HTTP reachability, image tags, and blocked service ports.

3. **Terraform — apply, drift check, and destroy completed.** Run `terraform -chdir=terraform fmt -recursive`, `init`, `validate`, `plan`, and `apply`. The configuration provisions a labeled Docker network and Nginx container on port 18082. A label change was applied, then a clean plan was checked. Finally resources were destroyed; `terraform/destroy.log` records this and state is empty. Since this exercise ends with destroy, the verifier checks the destroy record and skips a live drift check.

4. **Kubernetes — verified.** Minikube runs the three-replica frontend and backend, Postgres, and Redis. Apply manifests with `kubectl apply -f k8s`, inspect `kubectl get pods,svc,endpoints -n default`, and `kubectl rollout status deployment/ssed-frontend`. Delete one frontend Pod and observe its replacement. Windows `minikube image load` was unavailable, so built images were copied to the Minikube node using `docker save`, `docker cp`, and `minikube ssh -- docker load`. The verifier reaches the Service through `kubectl port-forward --address 172.20.64.1 -n default svc/ssed-frontend-svc 18081:80` at `http://172.20.64.1:18081`.

5. **Helm — verified.** The chart is `helm/ssed-makeup`. `helm lint --strict helm/ssed-makeup` and `helm template ... --set image.tag=1.0.0` validate structure and values. The destructive verifier successfully installed v1, upgraded to v2, rolled back to v1 as revision 3, and uninstalled the release in a temporary namespace. `service.nodePort` is left unpinned so Kubernetes can choose a free port; fixed port 30080 conflicted with the Minikube frontend Service.

6. **Monitoring — verified.** Compose maps Prometheus to host port 19091, Grafana to 13001, Node Exporter to 19101, and cAdvisor to 18086. Prometheus scrapes itself, TaskFlow backend, Node Exporter, and cAdvisor. Alert rules are in `monitoring/alerts.yml`; Grafana provisioning is in `monitoring/grafana/` with a Prometheus datasource and five-panel dashboard. Visit `http://localhost:19091/targets`, `http://localhost:19091/alerts`, and `http://localhost:13001` (admin/admin for this local lab). Query `up` and `rate(http_requests_total[5m])`; the app is at port 18080.

## Build commands

```powershell
./scripts/build-images.ps1 -Tag 1.0.0 -BackendUpstream backend:3000
docker push localhost:5001/ssed-frontend:1.0.0
docker push localhost:5001/ssed-backend:1.0.0
./scripts/build-images.ps1 -Tag 2.0.0
docker push localhost:5001/ssed-frontend:2.0.0
docker push localhost:5001/ssed-backend:2.0.0
```

For Kubernetes, set `-BackendUpstream ssed-backend-svc:3000`. Helm configures Nginx to use the backend Service in the same release. The v2.0.0 frontend shows a visible release marker.

## Verification

Run the Bash verifier inside WSL from the repo root. `verify.env` contains this workstation's ports and endpoints. Run a single suite with `bash verify.sh -c verify.env --suite lab1 -v` (replace `lab1` with `lab2` through `lab6`). The full command is `bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml`. Labs 4 and 5 delete a test Pod and create/remove a sandbox Helm release; Lab 3 is left in its requested clean-destroy state.

## Written answers

### Lab 1

A user-defined bridge isolates application networking, provides container-name DNS, and makes membership explicit. Nginx accepts public HTTP requests, serves the React build, and proxies `/api/` and `/health` to `backend:3000`. Forwarded `Host`, client IP, proxy chain, and scheme let backend logs and middleware retain the original request context.

### Lab 2

Build versioned images, tag and push them to a registry, configure registry reachability and trust for the VM Docker daemon, pull the images, create the application network and database/cache, start the backend with connection URLs and a secret, then start Nginx with only port 80 published. Verify HTTP from the host and inspect the VM containers and firewall rules.

### Lab 3

Terraform describes desired infrastructure declaratively. Providers translate HCL resources into API operations; state records real resource IDs and attributes so Terraform can compare desired and observed infrastructure. `init` installs providers, `plan` previews changes, `apply` makes changes and updates state, and `destroy` removes managed resources.

### Lab 4

`apiVersion` selects the Kubernetes API schema; `kind` selects resource type; `metadata` holds name, namespace, and labels; `spec` describes desired state. `replicas` sets desired Pod count. `selector` matches managed Pods. `template` is the Pod blueprint. Service `type` controls reachability; `port` is the Service port; `targetPort` receives traffic in the container.

### Lab 5

Helm renders chart templates from values and stores release revisions. Install creates the first revision; upgrade applies changed resources and creates a new revision; rollback restores an earlier configuration while creating another, higher-numbered revision (1 → 2 → 3); uninstall removes resources owned by the release.

### Lab 6

Prometheus scrapes and stores time-series metrics, evaluates alert rules, and exposes PromQL. Grafana queries Prometheus and presents dashboards. Metrics show trends and failures; alert rules turn thresholds or missing targets into actionable states; dashboards provide throughput, latency, error, and resource context for diagnosis.

## Notes

- `.env` contains ignored generated credentials. Replace example DB/JWT/Grafana secrets before use beyond this disposable local lab.
- Windows host firewall blocks inbound access to the WSL VM IP, so VM checks run inside WSL. A Windows service already forwards port 3000 into WSL; Lab 2 checks the other restricted ports (3001, 5432, 6379).
- Non-default host port mappings avoid conflicting with unrelated projects already running on this machine.
