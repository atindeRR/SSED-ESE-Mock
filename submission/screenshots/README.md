# Screenshots Index

## Captured Live Browser Screenshots
- `lab1-taskflow-ui.png` — TaskFlow UI served via Lab 1 Docker Compose Nginx reverse proxy (`http://127.0.0.1:80/`)
- `lab2-vm-taskflow-ui.png` — TaskFlow UI served from Multipass Ubuntu VM (`http://192.168.252.2:80/`)
- `lab4-k8s-taskflow-ui.png` — TaskFlow UI served via Kubernetes Service `ssed-frontend-svc` port-forward
- `lab6-prometheus-targets.png` — Prometheus `/targets` UI showing `prometheus`, `taskflow-backend`, `node-exporter`, and `cadvisor` UP
- `lab6-prometheus-alerts.png` — Prometheus `/alerts` UI showing configured alerting rules
- `lab6-grafana-login.png` — Grafana UI login screen (`http://127.0.0.1:3000`)

## Manual Screenshots Recommended
All command outputs and verification reports are saved in `submission/reports/`. Capture interactive screenshots in your browser/terminal if your rubric requires them:
- **Lab 6 Grafana Panels**: Open `http://127.0.0.1:3000/d/taskflow-observability` in Chrome (login `admin` / `admin`) and screenshot the 5 rendered panels (`Request Throughput`, `Response Latency`, `HTTP Error Rate`, `CPU Utilization`, `Memory Utilization`) after running `ab -n 300 -c 10 http://127.0.0.1:80/health`.
- **Lab 3**: `terraform -chdir=./terraform state list && tail -n 15 ./terraform/destroy.log`
- **Lab 4**: `kubectl get pods,svc -o wide`
- **Lab 5**: `helm lint --strict ./helm/ssed-makeup` and the `helm history` output from `submission/reports/verify-all-output.txt`
