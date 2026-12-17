# Verification & Screenshot Evidence Checklist

Store captured terminal outputs and browser/UI screenshots in this `evidence/` directory using descriptive filenames.

## Required Evidence Items

- [ ] `01-docker-compose-running.png` — `docker compose ps` showing `frontend`, `backend`, `postgres`, `redis` running cleanly
- [ ] `02-docker-network.png` — `docker network inspect ssed-app-net` showing custom bridge network & internal DNS resolution
- [ ] `03-frontend-browser.png` — TaskFlow UI loaded in browser via `http://127.0.0.1:80`
- [ ] `04-nginx-proxy-test.png` — `nginx -t` passing and `curl -I http://127.0.0.1/api/` / forwarding headers verified
- [ ] `05-registry-images.png` — `curl http://localhost:5000/v2/_catalog` and `docker images` showing `:1.0.0` images
- [ ] `06-vm-deployment-browser.png` — Vagrant/VirtualBox VM `docker ps` + `ufw status` + browser accessing `http://<VM-IP>`
- [ ] `07-terraform-plan-output-state.png` — `terraform plan`, `terraform apply`, `terraform output`, `terraform state list`, and `terraform destroy`
- [ ] `08-k8s-deployments-services.png` — `kubectl get deployments,services,pods` showing `ssed-frontend`, `ssed-frontend-svc`, `ssed-backend-svc`
- [ ] `09-k8s-three-replicas.png` — 3/3 `ssed-frontend` replicas `Running` and `Ready`
- [ ] `10-k8s-pod-self-healing.png` — Deleting one `ssed-frontend` Pod and observing automatic replacement with a new Pod UID
- [ ] `11-helm-history-rollback.png` — `helm history ssed-release` showing Revision 1 (`1.0.0`), Revision 2 (`2.0.0`), and Revision 3 (Rollback to 1)
- [ ] `12-prometheus-targets.png` — Prometheus UI (`http://localhost:9090/targets`) showing `UP` targets
- [ ] `13-grafana-dashboard.png` — Grafana UI (`http://localhost:3000`) showing TaskFlow Observability Dashboard with 4+ live panels
- [ ] `14-alert-status.png` — Prometheus Alerts UI (`http://localhost:9090/alerts`) showing alert rules (`pending` / `firing` during simulation)
- [ ] `15-verification-report.png` — Output of `./verify.sh -c verify.env --suite all ...`
