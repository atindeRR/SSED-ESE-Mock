# Lab 6: Prometheus, Alerting & Grafana Observability

## Stack Components

| Service | Image | Port | Purpose |
| :--- | :--- | :--- | :--- |
| **Prometheus** | `prom/prometheus:v2.55.1` | `9090` | Scrapes metrics, stores TSDB, evaluates `alerts.yml` |
| **Grafana** | `grafana/grafana:11.3.0` | `3000` | Visualizes PromQL dashboards (default login `admin` / `admin`) |
| **Node Exporter** | `prom/node-exporter:v1.8.2` | `9100` | Host/VM OS CPU, memory, disk, and network metrics |
| **cAdvisor** | `gcr.io/cadvisor/cadvisor:v0.49.1` | `8085` (→ `8080`) | Per-container CPU, memory, and I/O metrics |

Start the stack (after Lab 1 is running so `ssed-app-net` exists):

```bash
docker compose -f monitoring/docker-compose.yml up -d
```

## Incident Simulation & Alert Observation

### 1. Simulate Backend Service Downtime (`TaskFlowBackendDown`)
1. Stop the TaskFlow backend container:
   ```bash
   docker compose stop backend
   ```
2. Watch Prometheus Alerts (`http://localhost:9090/alerts`):
   - Within `15s`–`30s`, `up{job="taskflow-backend"}` drops to `0`.
   - `TaskFlowBackendDown` transitions from **Inactive** → **Pending** → **Firing** (after `for: 30s`).
3. On Grafana (`http://localhost:3000`), Nginx returns `502 Bad Gateway` for `/api/` requests and backend scrape metrics drop off.
4. Restore service:
   ```bash
   docker compose start backend
   ```

### 2. Simulate Elevated Traffic & Error Spike (`TaskFlowHighHttpErrorRate` / `TaskFlowHighRequestLatency`)
1. Generate burst traffic against `/api/` and `/health` (using `hey`, `ab`, or a `curl` loop):
   ```bash
   hey -n 1000 -c 25 http://127.0.0.1/health
   ```
   Or trigger 5xx errors by temporarily stopping PostgreSQL (`docker compose stop postgres`) while sending requests to `/api/auth/login` or `/health` (which returns HTTP `503`).
2. Observe the throughput spike, error rate jump, and p95 latency change on the **TaskFlow Observability Dashboard** in Grafana, and confirm `TaskFlowHighHttpErrorRate` / `TaskFlowHighRequestLatency` evaluate in Prometheus (`http://localhost:9090/alerts`).
3. Restore PostgreSQL if stopped:
   ```bash
   docker compose start postgres
   ```
