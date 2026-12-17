# AI316B · TaskFlow localhost practical

Run Bash scripts from the repository root with Docker Desktop running. Use a fresh lab environment with the manual's storage allowance. Each section includes the written answers and a reproducible check.

## 1 · Network and reverse proxy

Copy .env.example to .env on a fresh clone. Replace the password in both places and set a random JWT_SECRET. Keep the file private.

    docker compose up -d --build
    docker compose exec frontend nginx -t
    docker compose exec frontend nginx -s reload
    curl http://127.0.0.1/health

Docker's user-defined bridge provides automatic service-name DNS and separates this project from containers on the default bridge. A replacement backend can change IP without a configuration edit. Reload Nginx after replacing the backend so it resolves the new address. Only the web port is published. Nginx serves the React build and forwards API and health traffic to backend:3000. Host preserves the requested hostname, X-Real-IP records the peer, X-Forwarded-For carries the proxy chain and X-Forwarded-Proto records the incoming scheme. These support logs and redirects. Trust forwarded identity only from known proxies.

## 2 · Registry and Ubuntu VM

The tested Windows setup uses a dedicated VirtualBox VM named TaskFlow-Lab with its disk in D:\TaskFlowLab. It has a NAT adapter for downloads and a host-only adapter at 192.168.56.42. Ubuntu 24.04 cloud-init installed Docker, Compose and UFW. Only SSH and HTTP are allowed. The registry stays on host loopback. To redeploy to that running VM from Git Bash use the following command after confirming the SSH key path in verify.env.

    bash virtualbox-deploy.sh

The following is an alternative for a fresh Multipass installation. Do not run it on the existing lab.

    docker run -d -p 127.0.0.1:5000:5000 --name local-registry registry:2
    bash vm.sh

Build and tag each image with the registry and version, push the layers and manifest, then provision Ubuntu and Docker. Allow SSH and HTTP through UFW. Transfer the Compose definition, private environment and SQL over a trusted connection. An SSH reverse tunnel lets the VM pull from localhost:5000 without exposing an unauthenticated registry on the LAN. Start in detached mode without building, check /health from the host and inspect docker ps in the VM. Only Nginx publishes a port. The script creates a new Multipass instance and updates local verification settings. Keep local key paths out of submissions.

## 3 · Terraform

    bash tf.sh

HCL declares the desired resources. The Docker provider translates resource operations into engine calls. State maps those declarations to actual container and network IDs, enabling drift detection. Keep it private. This exercise adds a second frontend on 127.0.0.1:18088 with its own edge network and the Lab 1 API network. Leave Compose running.

Init installs providers. Plan compares configuration, refreshed infrastructure and state. Apply executes the saved changes and updates state. Destroy removes the managed resources. The script prints the endpoint and state list, requires an unchanged plan to exit 0, changes the stage label, then removes both Terraform resources. See terraform/destroy.log.

## 4 · Kubernetes

The current cluster already exists. In PowerShell select it for the current session with the following commands. The kubeconfig and VM key are private and excluded from this archive.

    $env:KUBECONFIG = 'D:\TaskFlowLab\config'
    kubectl get pods,svc
    kubectl port-forward svc/ssed-frontend-svc 8081:80

For a new cluster, use the script below. It expects the local registry and the versioned images from Lab 2. The image helper briefly attaches the registry to the Kind network and imports only the Linux amd64 manifests. This avoids missing platform digests when exporting images from Docker Desktop.

    bash cluster.sh

Creates a dedicated Kind cluster and switches kubectl to kind-taskflow. The script loads both images, creates a Secret from .env, applies the manifests, deletes one frontend pod and checks recovery and HTTP access. For continued access use kubectl port-forward svc/ssed-frontend-svc 8081:80. The database is ephemeral in this teaching cluster.

| Field | Meaning in TaskFlow |
|---|---|
| apiVersion | API schema, apps/v1 for Deployments and v1 for Services |
| kind | Resource type the API creates |
| metadata | Object identity and labels |
| spec | Desired state reconciled by Kubernetes |
| replicas | Desired number of pods, three for the UI |
| selector | Matches pod labels for controller ownership or Service routing |
| template | Pod labels and runtime configuration copied into replacements |
| type | NodePort exposes the UI on node port 30080. ClusterIP keeps the API internal |
| port | Port clients use on the Service |
| targetPort | Destination listener on each selected pod |

## 5 · Helm

    bash release.sh

Use the Kind cluster from Lab 4. Deploy one release per namespace. Helm renders templates with values and stores release history. Install creates revision 1. Upgrade changes the UI footer and image to 2.0.0 at revision 2. Treat the new banner as a failed acceptance test. Rollback reapplies revision 1 as revision 3 so the upgrade remains auditable. Uninstall removes chart-managed resources. The script checks the served HTML after each change and lists leftovers.

## 6 · Observability

    bash incident.sh

Open http://127.0.0.1:3002/d/taskflow/taskflow and http://127.0.0.1:9090/alerts. Grafana uses the manual's local admin credentials. Prometheus scrapes five-second samples, stores time series, evaluates PromQL and changes alert state. Grafana queries those series and plots the results. Node exporter measures Docker's Linux environment on Windows.

Compare throughput and p95 latency against CPU and memory to identify saturation. A p95 above 500 ms for 30 seconds triggers SlowResponse. A failed scrape for 15 seconds triggers BackendDown. Check 5xx traffic alongside availability because a stopped API cannot emit errors. A pending alert filters short transients. In production route firing alerts through Alertmanager to an on-call receiver and correlate timestamps with logs. This lab uses the local alerts UI.

## Grading

Use normal Git Bash path conversion so curl can save the VM response under the verifier's temporary directory. The verifier also checks that host port 3000 is closed. A different local project publishes that port. Coordinate a short maintenance window with its owner before rerunning. Grafana uses 3002. The live Terraform test requires both Lab 3 resources and TF_EXPECT_DESTROYED=false. After teardown the supplied verifier skips that one test.

Run bash grade.sh for strict checks. Only on the dedicated Kind cluster, run bash grade.sh --allow-destructive for the pod replacement and temporary release tests. Review report.json and junit.xml. Missing prerequisites do not constitute passing checks.
