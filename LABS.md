# TaskFlow lab submission

Run these commands from the repository root in Bash. The local Compose endpoint uses port **8082**. The VM uses port **80**, Terraform uses port **8083**, and Kubernetes is reachable through a port-forward on **8081**.

The [evidence index](evidence/README.md) links to the screenshots, lifecycle output, and automated verification reports.

## Lab 1 · Docker Compose and Nginx

```bash
cp -n .env.example .env
docker compose up --build --wait
docker compose ps
docker compose exec -T frontend nginx -t
docker compose exec -T frontend nginx -s reload
curl -fsS http://127.0.0.1:8082/health
bash verify.sh -c verify.env --suite lab1 --strict
```

1. A user-defined bridge gives services automatic DNS by name and separates this application's internal traffic from containers on other Docker networks. Containers can reach PostgreSQL, Redis, and the API over that bridge without publishing their ports.
2. Nginx serves the compiled React application and forwards `/api`, `/api/*`, and `/health` to Express. `Host` preserves the public hostname, `X-Real-IP` identifies the immediate client, `X-Forwarded-For` adds the client to the proxy chain, and `X-Forwarded-Proto` records the incoming scheme. The backend can use those values for logging and URL generation when it trusts the reverse proxy.

## Lab 2 · Registry and Ubuntu VM

```bash
docker run -d --name ssed-local-registry --restart unless-stopped -p 5000:5000 registry:2
docker compose push frontend backend

multipass launch 24.04 --name ssed-taskflow --cpus 2 --memory 2G --disk 12G \
  --cloud-init vm/cloud-init.yml
# Add your SSH public key to ubuntu's authorized_keys on the guest.
multipass list
bash vm/deploy.sh ubuntu@VM_IP /absolute/path/to/key HOST_IP:5000
curl -fsS http://VM_IP/health
```

On WSL with `/dev/kvm`, `vm/start-qemu.sh` can boot an Ubuntu 24.04 cloud image with the same cloud-init configuration. Pass the image, an SSH public key, the WSL interface IP, and a new working directory on the WSL filesystem. The script forwards SSH and HTTP from that interface to the guest. In QEMU user networking, the guest can reach a registry listening on the WSL host through `10.0.2.2:5000`. The guest Compose override gives its Docker bridge a separate subnet so guest traffic back to the WSL host uses the VM's external interface. If `10.77.0.0/24` is already in use on your host or guest, set `TASKFLOW_VM_SUBNET` in the guest's `~/ssed-taskflow/.env` before deployment. Set `VM_PUBLIC_IP`, `VM_SSH_USER`, and `VM_SSH_KEY` in a local copy of `verify.env`, then run the Lab 2 suite with that copy.

**Written answer.** Build the images and tag each with the registry hostname, repository name, and a version. Push them and confirm the manifests exist. Provision Docker on the VM and point it at the registry address that resolves from inside the guest. Pull the versioned tags and start the web, backend, database, and cache with their configuration and runtime credentials. Permit SSH and HTTP in the guest firewall, publish only the web port, then check the web response, container status, and internal port isolation from the host.

## Lab 3 · Terraform

Supply `TF_VAR_postgres_password` and `TF_VAR_jwt_secret` from your local lab secrets. With the native Windows Terraform executable and Docker Desktop, set `DOCKER_HOST=npipe:////./pipe/dockerDesktopLinuxEngine`. Use the Unix socket default when both tools run on Linux.

```bash
terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform init
terraform -chdir=terraform plan -out=tfplan
terraform -chdir=terraform apply tfplan
terraform -chdir=terraform output
curl -fsS http://127.0.0.1:8083/health
terraform -chdir=terraform state list
terraform -chdir=terraform plan -detailed-exitcode
terraform -chdir=terraform plan -var=environment_label=lab3-reviewed -out=tfplan
terraform -chdir=terraform apply tfplan
terraform -chdir=terraform plan -var=environment_label=lab3-reviewed -detailed-exitcode
set -o pipefail
terraform -chdir=terraform destroy -var=environment_label=lab3-reviewed -no-color 2>&1 | tee terraform/destroy.log
```

A zero exit code on an unchanged plan indicates zero drift. Use `TF_EXPECT_DESTROYED=true` in the verification profile after saving the destroy log. Saved plan files may contain credentials and belong outside Git.

1. Terraform reads a desired set of resources and uses dependencies and the provider's API to compare them with the existing resources. The Docker provider manages images, containers, networks, and volumes. State links Terraform resource addresses to Docker objects and records their last known attributes.
2. `init` initializes the working directory and installs providers. `plan` reads the current resources and previews changes. `apply` executes the plan and updates state. `destroy` plans and removes the managed resources, then updates state to reflect their removal.

## Lab 4 · Kubernetes

```bash
kind create cluster --name ssed-labs
kind load docker-image --name ssed-labs postgres:16-alpine redis:7-alpine \
  localhost:5000/ssed-frontend:1.0.0 localhost:5000/ssed-backend:1.0.0
kubectl apply -f k8s
kubectl rollout status deployment/ssed-frontend
kubectl get deploy,pods,svc
kubectl port-forward svc/ssed-frontend-svc 8081:80
```

If `kind load docker-image` reports a missing digest for an OCI image, pull the TaskFlow images from the local registry through the Kind network. For the single-node amd64 cluster in this run:

```bash
docker network connect kind ssed-local-registry
for image in ssed-backend:1.0.0 ssed-frontend:1.0.0 ssed-frontend:2.0.0; do
  docker exec ssed-labs-control-plane ctr -n k8s.io images pull \
    --platform linux/amd64 --plain-http "ssed-local-registry:5000/$image"
  docker exec ssed-labs-control-plane ctr -n k8s.io images tag --force \
    "ssed-local-registry:5000/$image" "localhost:5000/$image"
done
```

In another terminal, check `curl -fsS http://127.0.0.1:8081/health`. For the self-healing check, delete one frontend Pod and watch its replacement become ready. The verifier can perform that check on the dedicated lab cluster with `--allow-destructive`. The static manifest uses a local-demo Secret and PostgreSQL PVC. When changing PostgreSQL's initial schema, synchronize `backend/db/init.sql`, `k8s/schema.yml`, and `helm/ssed-makeup/files/init.sql`.

| Field | Purpose |
| --- | --- |
| `apiVersion` | Selects the API group and version for the resource. |
| `kind` | Identifies the resource type, such as Deployment or Service. |
| `metadata` | Gives the object its identity and holds labels or annotations. |
| `spec` | Declares the desired configuration. |
| `replicas` | Sets the number of Pods a Deployment should maintain. |
| `selector` | Finds Pods by label. A Deployment manages its selected Pods and a Service routes to its selected ready endpoints. |
| `template` | Describes each Pod created by the Deployment, including its labels, containers, and probes. |
| Service `type` | Controls exposure. ClusterIP serves the cluster internally and NodePort also opens a port on each node. |
| Service `port` | Gives clients the port to connect to on the Service. |
| Service `targetPort` | Gives the port on the selected Pods where the Service sends traffic. |

## Lab 5 · Helm release

```bash
docker build --build-arg 'VITE_RELEASE_LABEL=TaskFlow 2.0 - Release preview' \
  -t localhost:5000/ssed-frontend:2.0.0 frontend
docker push localhost:5000/ssed-frontend:2.0.0
kind load docker-image --name ssed-labs localhost:5000/ssed-frontend:2.0.0
helm lint --strict helm/ssed-makeup
helm install ssed-release helm/ssed-makeup -n ssed-release --create-namespace --wait
helm upgrade ssed-release helm/ssed-makeup -n ssed-release --set image.tag=2.0.0 --wait
helm history ssed-release -n ssed-release
helm rollback ssed-release 1 -n ssed-release --wait
helm history ssed-release -n ssed-release
helm uninstall ssed-release -n ssed-release --wait
kubectl get deployments,pods,services,pvc -n ssed-release
```

Port-forward `svc/ssed-release-frontend` in the `ssed-release` namespace to inspect the login screen. Version `2.0.0` intentionally shows preview copy on the login screen as the example release defect. The rollback restores the original copy.

**Written answer.** An install renders the chart with its values, creates the resources, and records revision 1 of the named release. An upgrade reconciles the resources with the newly rendered chart and records the next revision. Rolling back to revision 1 reapplies that revision's content and creates revision 3 after an upgrade to revision 2. Uninstall removes the release resources and purges its history by default.

## Lab 6 · Prometheus and Grafana

```bash
docker compose -f monitoring/compose.yml up -d
docker compose -f monitoring/compose.yml exec -T prometheus promtool check rules /etc/prometheus/alerts.yml
curl -fsS 'http://127.0.0.1:9090/api/v1/targets' | jq '.data.activeTargets[] | [.labels.job, .health]'
docker compose stop backend
# Check Prometheus /alerts and Grafana's Backend availability panel after 15–25 seconds.
curl -fsS 'http://127.0.0.1:9090/api/v1/alerts' | jq '.data.alerts[] | {name: .labels.alertname, state}'
docker compose start backend
```

Before the stop, send traffic to `http://127.0.0.1:8082/health` for at least two scrapes to populate the HTTP-rate and latency panels. Open [TaskFlow Operations](http://127.0.0.1:3000/d/taskflow-overview) with the lab Grafana credentials in `verify.env`. During the outage, a local profile with `REQUIRE_FIRING_ALERT=true` makes the verifier require a pending or firing alert.

For a combined Labs 1–6 run, start monitoring with `GRAFANA_PORT=3002 docker compose -f monitoring/compose.yml up -d` and set `GRAFANA_URL="http://127.0.0.1:3002"` in the verification profile. This leaves host port 3000 available for Lab 1's isolation check. Set the profile's Grafana credentials to match the running instance.

1. Prometheus scrapes and stores time series, evaluates PromQL, and transitions alerts through their configured states. Grafana reads those series from its Prometheus data source and presents them in dashboards.
2. Metrics describe what the system is doing, such as the request count, the latency histogram, and the scrape result. Alert rules detect a sustained breach and can forward notifications through Alertmanager when configured. A dashboard aligns those signals with CPU and memory so an operator can see when an issue began and investigate its scope.
