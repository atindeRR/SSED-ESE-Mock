# GitHub Actions CI/CD

Two workflows live in `.github/workflows/`:

| Workflow | File | Triggers | Purpose |
| :--- | :--- | :--- | :--- |
| SSED ESE - CI Evaluation | `ci.yml` | push to `main`, pull request to `main`, manual `workflow_dispatch` | Validate configs, build images, run supported automated tests and static validation |
| SSED ESE - Publish and Verify | `publish.yml` | push to `main`, manual `workflow_dispatch` (optional version input) | Build versioned images, publish to GHCR, pull and run them to verify |

## 1. CI Evaluation (`ci.yml`)

Steps on `ubuntu-latest`:

1. Checkout and show run identity.
2. Create a CI-only `.env` with dummy local credentials (not a real secret).
3. Validate application and monitoring Compose files with `docker compose config --quiet`.
4. Check shell script syntax (`bash -n verify.sh`, `vm/create-vm.sh`, `vm/deploy-vm.sh`).
5. Build frontend and backend Docker images with `docker compose build`.
6. Start the stack with `docker compose up -d`, wait for `/health` through Nginx.
7. Run an API functional test through Nginx: register, login, create task, list tasks (real HTTP checks).
8. Run the supported verification suite: `./verify.sh -c verify.env --suite lab1 --strict -v`.
9. Validate Kubernetes manifests with `kubeconform -strict` (v0.6.7, Kubernetes 1.30 schemas).
10. Validate Terraform: `terraform fmt -check -recursive`, `init -backend=false`, `validate` (Terraform 1.9.8).
11. Validate Helm: `helm lint --strict` and `helm template` with `--set` overrides (Helm 3.16.4).
12. Validate monitoring: YAML parse of `monitoring/**/*.yml`, dashboard JSON (>= 4 panels, every panel has a non-empty PromQL), `promtool check config` and `promtool check rules` via the `prom/prometheus:v2.55.1` image.
13. Upload `ci-output/` (container status and logs) and write a job summary, then always clean up with `docker compose down -v`.

## 2. Publish and Verify (`publish.yml`)

Permissions: `contents: read`, `packages: write` (needed for GHCR). It uses the built-in `GITHUB_TOKEN`, so no extra secret is required.

1. Compute lowercase image names: `ghcr.io/<owner>/ssed-frontend` and `ghcr.io/<owner>/ssed-backend`.
   Version tag comes from `frontend/package.json` (currently `1.0.0`) or the manual `version` input.
   Each image is tagged with the version and `sha-<short-sha>`.
2. Login to `ghcr.io` with `docker/login-action@v3` (`github.actor` + `GITHUB_TOKEN`).
3. Build and push frontend (`VITE_APP_VERSION` build arg set to the version) and backend with `docker/build-push-action@v6`.
4. Verify published images: `docker buildx imagetools inspect` for both tags of both images and `docker pull` each reference.
5. Create a temporary Compose file (`$RUNNER_TEMP/verify-compose.yml`) that uses only the published GHCR images for frontend and backend (plus `postgres:16-alpine` and `redis:7-alpine`), then `docker compose up -d`.
6. Check `/health` and `/` through Nginx, then run register/login/create-task against the published frontend+backend.
7. Write a summary with the published image references, upload `image-inspect.txt`, and always remove the temporary deployment.

## 3. What is NOT tested on GitHub-hosted runners (limitations)

These labs depend on local infrastructure that GitHub-hosted runners do not have. They stay local and are covered by the saved evidence in `evidence/`.

| Feature | Why it cannot run on GitHub-hosted runners | Where it is verified |
| :--- | :--- | :--- |
| Lab 2 VirtualBox VM, static host-only IP `192.168.56.150`, SSH key, UFW port checks, host local registry `localhost:5000` | Needs VirtualBox and a nested host-only network with a running Ubuntu VM; GitHub runners have no VirtualBox or persistent host-only IP | Local `verify.sh --suite lab2` (5/5 PASS) + `evidence/lab2/` |
| Lab 3 `terraform apply` / `destroy` against Docker Desktop on Windows named pipe | The provider host is `npipe:////./pipe/dockerDesktopLinuxEngine`; runners use Linux Docker socket and the lab state was destroyed on purpose | Local live run 6/6 PASS + `terraform/destroy.log`; CI only validates fmt/init/validate |
| Lab 4 live Minikube cluster, Pod self-healing chaos test, NodePort/port-forward traffic | Needs a running Kubernetes cluster (Minikube/Kind) and loaded local images; not started in CI | Local `verify.sh --suite lab4 --allow-destructive` (7/7 PASS) + `evidence/lab4/` |
| Lab 5 live Helm release lifecycle (install/upgrade/rollback/uninstall with local image tags `localhost:5000/...`) | Needs a cluster with locally loaded images; CI validates chart lint/template only | Local `verify.sh --suite lab5 --allow-destructive` (6/6 PASS) + `evidence/lab5/` |
| Lab 6 live Prometheus/Grafana stack, alert firing (backend stopped), Grafana dashboard API, localhost ports 9090/3000/9100/8085 | Needs the Compose stack running with the shared `repo_app-net` and a simulated outage; CI validates config and rules only | Local `verify.sh --suite lab6` (5/5 PASS) + `evidence/lab6/` |
| `verify.sh --suite all --allow-destructive --strict` full 38-test grading | Includes all local-only suites above and needs VM, Minikube, Terraform state and running monitoring | Run locally on the lab machine |

The workflows do not fake or skip verification: they run every check that is valid on a standard Ubuntu runner, and the limitations are listed clearly here and in the CI job summary.
