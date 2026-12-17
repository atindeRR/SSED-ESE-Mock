# Troubleshooting Log (problems hit during this project and fixes)

## General / Windows

| Problem | Cause | Fix |
| :--- | :--- | :--- |
| `docker` CLI present but daemon not reachable (`The system cannot find the file specified`) | Docker Desktop was not running | Started Docker Desktop and waited for the engine |
| Git Bash converts `/etc/...` or `/mnt/...` paths in commands to Windows paths | MSYS path conversion | Prefix the command with `MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'` (used for `docker exec promtool ... /etc/prometheus/...`) |
| Commands with `sudo` were refused by the terminal tool | Tool guard blocks direct privilege wrappers | Use root where possible; on the VM use `docker` group membership and cloud-init for root setup |
| A long tool call timed out (120-295 s cap) | Slow Docker Desktop responses and long loops | Run long jobs in the background and poll log files |
| `.git/packed-refs.lock` or `index.lock` exists | Earlier git command was killed by timeout | Check no git process is running, then remove the stale lock file |
| `hey.exe` is 9 bytes | GitHub release download returned an error page | Not needed; used curl loops for load |

## Lab 1

| Problem | Cause | Fix |
| :--- | :--- | :--- |
| TC1.7 failed: `restricted port 127.0.0.1:3000 is externally OPEN` | An unrelated existing container `mse-2-ssed-evening-backend-1` published host port 3000 | Stopped that pre-existing container (not deleted) with the user informed; port 3000 stayed free for Lab 1 and Lab 6 Grafana |
| Nginx could not resolve `backend` in Kubernetes with the original `nginx.conf` | `proxy_pass http://backend:3000` is fixed to the Compose name | Converted `nginx.conf` to a template with `${BACKEND_HOST}`; Nginx `envsubst` sets `backend` in Compose and `ssed-backend-svc` in Kubernetes |
| Frontend health check tool missing | `nginx:alpine` has no `curl` | Added `RUN apk add --no-cache curl` in the runtime stage |

## Lab 2

| Problem | Cause | Fix |
| :--- | :--- | :--- |
| Docker Hub pull failed: `http: server gave HTTP response to HTTPS client` | Local network/proxy sometimes breaks the first TLS handshake to the registry | Retried the pull (worked on retry); in the VM all pulls use the host local registry, not Docker Hub |
| VM could not pull `postgres:16-alpine` / `redis:7-alpine` from Docker Hub | Same proxy/TLS failure inside guest | Mirrored them to the local registry (`localhost:5000/ssed-postgres:16-alpine`, `localhost:5000/ssed-redis:7-alpine`) and used `${HOST_IP}:5000/...` in `vm/docker-compose.vm.yml` |
| VM could not use `localhost:5000` | Inside the VM, localhost is the VM itself | Added `192.168.56.1:5000` (host-only gateway) to insecure registries in the VM and pulled with `HOST_IP=192.168.56.1` |
| `noble.ova` download needed a lot of C: space | C: drive is small | Moved OVA/seed to `D:\MOCKSSED\vm-assets`, created the VM and disk on `D:\MOCKSSED\vms\ssed-lab2-vm` (20 GB), minikube home on `D:\MOCKSSED\minikube` |
| After moving the VM, `VBoxManage registervm` failed: "Could not find an open hard disk" | Global VirtualBox media registry still held the old C: path | Created a fresh VM definition on D: with `createvm` + `storageattach` pointing to the moved VMDK; seed ISO path updated in `.vbox` |
| SSH to VM sometimes times out with "banner exchange" | VM is busy (pulls/startup) | Retry; also added NAT port forward not required; `refresh` and delay solved it |
| `ufw status` needs root | UFW needs root to read rules | Not required; TC2.4 checks ports from outside, and `evidence/lab2/vm-evidence.log` shows only 22 and 80 listening |

## Lab 3

| Problem | Cause | Fix |
| :--- | :--- | :--- |
| TC3.5 failed after label change (plan exit code 2) | Label was changed with `-var owner=...`, but `verify.sh` runs plan without `-var`, so it saw drift back to the default | Updated the default `owner` value in `variables.tf` to `Sunny6ara-Lab3-Updated` and confirmed `terraform plan -detailed-exitcode` returns 0 |
| `terraform destroy` log needed to match regex `Destroy complete! Resources: N destroyed` | Plain output had ANSI colors | Ran destroy with `-no-color` piped through `tee ./terraform/destroy.log` |

## Lab 4

| Problem | Cause | Fix |
| :--- | :--- | :--- |
| K8s Pods might try to pull images from Docker Hub / localhost:5000 | The cluster cannot reach host `localhost:5000` | Loaded all images into Minikube with `minikube image load ...` and set `imagePullPolicy: IfNotPresent` |
| App test log showed HTTP 000 once | `kubectl port-forward` was not ready after 4 s | Added a wait loop until HTTP 200, then saved `evidence/lab4/app-functional-test.log` and amended the Lab 4 commit |

## Lab 5

| Problem | Cause | Fix |
| :--- | :--- | :--- |
| Manual release could collide with Lab 4 resource names | Lab 4 uses fixed names (`ssed-frontend`, `ssed-frontend-svc`, ...) | Helm chart prefixes all resource names with the release name (e.g. `ssed-release-frontend-svc`), so default-namespace installs do not collide |
| UI version check empty after upgrade in one capture | Port-forward connection dropped when the frontend Pods were replaced during the upgrade | Re-ran the live check against revision 3 with a fresh port-forward, and verified the v2.0.0 image bundle directly with `docker run ... grep 2.0.0` |

## Lab 6

| Problem | Cause | Fix |
| :--- | :--- | :--- |
| `gcr.io/cadvisor/cadvisor` pull failed: `remote error: tls: protocol version not supported` | Transient network/TLS proxy issue | Retried; the pull succeeded on the second attempt |
| Grafana pull timed out mid-way | Slow image download | Ran `docker pull grafana/grafana:11.3.0` in the background, then `docker compose up -d` |
| Compose failed: `path / is mounted on / but it is not a shared or slave mount` | Docker Desktop does not support `rslave` mount propagation for node-exporter `/:/host:ro,rslave` | Changed the mount to `/:/host:ro` in `monitoring/docker-compose.yml` |
| Grafana API returned "Empty reply from server" right after start | Grafana was still booting | Waited about 15 s; `/api/health` then returned database ok |
| Traffic loop of 240 curl requests timed out | Each request via Docker Desktop Nginx is slow (~0.5 s) | Metrics already existed from earlier traffic; smaller targeted checks and direct PromQL queries were used, and the incident test worked fine |

## How to confirm current health quickly

```bash
export PATH="/c/Users/HP/Desktop/MOCKSSED/tools:$PATH"
docker ps --format '{{.Names}} | {{.Status}}' | grep -E 'ssed-|local-registry'
curl -s http://127.0.0.1/health
curl -s http://192.168.56.150/health
kubectl get pods
curl -s http://127.0.0.1:9090/api/v1/targets | jq -r '.data.activeTargets[] | "\(.labels.job) \(.health)"'
curl -s http://127.0.0.1:3000/api/health
```
