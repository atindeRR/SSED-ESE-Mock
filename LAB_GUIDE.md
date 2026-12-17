# TaskFlow practical
Run the commands from the project root in Bash. Use Docker Compose, jq, curl, SSH, Terraform, kubectl, Minikube and Helm 3. For a fresh checkout, copy `.env.example` to `.env`, replace the sample secrets and make sure the password in `DATABASE_URL` matches `POSTGRES_PASSWORD`. Keep local credentials and SSH keys private.

## Verification results

[View screenshots of TaskFlow, the server health checks and all six verification runs](docs/screenshots/README.md)

These results come from separate runs of the supplied `verify.sh` on 17 December 2026. The scripts below describe a replay using Minikube. The recorded runs used Kind inside a dedicated Ubuntu VM for Labs 4 and 5 and the same VM's Compose stack for Lab 6.

| Lab | Checks passed | Points | Observation |
| --- | ---: | ---: | --- |
| 1. Compose | 9 | 18/18 | Registration and health requests reached the backend through Nginx. |
| 2. VM | 5 | 12/12 | HTTP and SSH worked. The backend, database and cache ports were closed. |
| 3. Terraform | 6 | 15/15 | The live plan showed no drift. A separate teardown check confirmed empty state and skipped the live plan. |
| 4. Kubernetes | 7 | 20/20 | The deployment recovered three ready replicas in 18 seconds. |
| 5. Helm | 6 | 18/18 | The full release upgraded and rolled back. The timed verification used the shared backend described below. |
| 6. Monitoring | 5 | 17/17 | All three targets were up. ServiceDown fired during the outage and cleared after recovery. |

## 1. Proxy
Run `bash lab.sh 1`. Open http://127.0.0.1 and test registration. Capture docker compose ps and /health. A custom bridge supplies DNS by service name and isolates the project. Only Nginx publishes a loopback port. It serves React and forwards API requests to backend:3000 with the original host, client address, proxy chain and protocol for logging and URL generation.

## 2. VM
Run `bash lab.sh publish` once to start a loopback registry and push both versioned images. Use a separate Ubuntu VM on a private network with Docker Compose installed. Set VM_PUBLIC_IP, VM_SSH_USER and absolute VM_SSH_KEY in verify.env. Check SSH works first. On the fresh VM allow OpenSSH and 80/tcp in ufw before enabling it. Do not change an existing VM's firewall. From WSL run these commands with the VM details configured.

    source verify.env
    dest="$VM_SSH_USER@$VM_PUBLIC_IP"
    tar czf - vm.yml .env backend/db/init.sql | ssh -i "$VM_SSH_KEY" "$dest" 'umask 077; mkdir taskflow && tar xzf - -C taskflow && chmod 644 taskflow/backend/db/init.sql'
    ssh -i "$VM_SSH_KEY" -R 127.0.0.1:5000:127.0.0.1:5000 -o ExitOnForwardFailure=yes "$dest" 'cd taskflow && docker compose -f vm.yml pull && docker compose -f vm.yml up -d'
    curl -f "http://$VM_PUBLIC_IP/health"
    bash lab.sh 2

The reverse SSH tunnel lets the VM pull from the host registry over its own loopback. After pulling, Compose starts the two images alongside private database and cache services. Only the web port is published.

## 3. Terraform
Keep Lab 1 running. Run `bash lab.sh 3`. Review before approving. The Docker provider maps declared resources to Docker operations. State associates the resource names with actual IDs. Init installs the provider, plan previews changes, apply creates the network and a second frontend sharing Lab 1's API, and destroy removes Terraform-managed resources. Inspect http://127.0.0.1:18080. Exit 0 on an unchanged detailed plan means no drift. Change stage in terraform/main.tf and re-run plan and apply. After checking the changes run `terraform -chdir=terraform destroy 2>&1 | tee terraform/destroy.log`, set TF_EXPECT_DESTROYED=true and rerun the lab3 verifier.

## 4. Kubernetes
Run `bash lab.sh 4` once with a new ssed profile. This selects that context. The database here is ephemeral. Use `kubectl port-forward svc/ssed-frontend-svc 8081:80` and visit localhost:8081. Watch `kubectl get pods -w` while deleting one specific lab frontend pod with `kubectl --context ssed delete pod POD_NAME`. For the verifier to perform this test, run `bash verify.sh -c verify.env --suite lab4 -v --strict --allow-destructive` after confirming that the active context is the isolated lab cluster.
apiVersion selects the API schema, kind the resource type, metadata its identity and spec its desired state. replicas sets the count, selector matches labels and template defines each Pod. Service type controls exposure, port accepts traffic and targetPort routes it to the container.

## 5. Helm
Run `bash lab.sh 5` once. Install records revision 1 and upgrade introduces the teal banner in revision 2. Test using `kubectl -n ssed-demo port-forward svc/ssed-frontend-svc 8082:80`. Treat the banner as a UI regression. Run `helm rollback ssed-release 1 -n ssed-demo --wait` and restart port forwarding. Confirm the banner disappears. History now shows revision 3 with the original configuration. Uninstall removes release resources. Check only this demo namespace.

    helm history ssed-release -n ssed-demo
    helm uninstall ssed-release -n ssed-demo
    kubectl get deploy,pods,svc -n ssed-demo
    bash verify.sh -c verify.env --suite lab5 -v --strict --allow-destructive

The verifier creates its own temporary namespace. The standalone stack took longer to start than the verifier's 60-second Helm deadline on the single-CPU VM. For the successful retry, the VM's copy of `values.yaml` used `replicaCount: 1` and `sharedBackend: ssed-backend-svc.default.svc.cluster.local`. This creates a DNS alias to the existing Lab 4 backend. Leave `sharedBackend` empty for the default standalone deployment.

## 6. Monitoring
Run `bash lab.sh 6`. Prometheus collects time series and evaluates alert conditions. Grafana queries them to display trends. Check localhost:9090/targets and localhost:3000 (local default admin/admin). Exporter visibility depends on Docker Desktop's Linux VM. Run Lab 1's port isolation check before starting Grafana, which uses port 3000. For an incident stop only this project's backend with `docker compose stop backend`. Wait 30 seconds, capture ServiceDown at localhost:9090/alerts and the availability panel, then run `docker compose start backend`. Confirm recovery. Compare P95 latency and errors with CPU and memory to diagnose load. External notifications would require Alertmanager routing.
