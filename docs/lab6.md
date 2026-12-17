# Lab 6 - Observability, Alerting and Dashboards (Prometheus + Grafana)

Result: **5/5 PASS** - logs: `evidence/lab6/verify-lab6.log`, `monitoring-targets-and-rules.log`, `traffic-and-metrics.log`, `incident-simulation.log`, `grafana-dashboard.log`.

## Implementation

Stack started with `docker compose -f monitoring/docker-compose.yml up -d` on network `monitoring-net`, with Prometheus also attached to external Lab 1 network `repo_app-net` so it can scrape `backend:3000/metrics`.

| Container | Image | Host port | Purpose |
| :--- | :--- | :--- | :--- |
| `ssed-prometheus` | `prom/prometheus:v2.55.1` | 9090 | Metrics scrape, PromQL, alert evaluation |
| `ssed-grafana` | `grafana/grafana:11.3.0` | 3000 | Dashboards, provisioning |
| `ssed-node-exporter` | `prom/node-exporter:v1.8.2` | 9100 | Host CPU/memory metrics |
| `ssed-cadvisor` | `gcr.io/cadvisor/cadvisor:v0.49.1` | 8085 -> 8080 | Container CPU/memory metrics |

`monitoring/prometheus.yml`:

- `scrape_interval` and `evaluation_interval` 5s.
- `rule_files: ["/etc/prometheus/alerts.yml"]`.
- Jobs: `prometheus` (localhost:9090), `backend` (backend:3000, `metrics_path: /metrics`), `node-exporter` (node-exporter:9100), `cadvisor` (cadvisor:8080).

`monitoring/alerts.yml` (group `taskflow.rules`):

| Alert | Expression | For | Meaning |
| :--- | :--- | :--- | :--- |
| `HighResponseLatency` | `histogram_quantile(0.95, sum by (le) (rate(http_request_duration_seconds_bucket[1m]))) > 0.2` | 15s | p95 response time above 200 ms |
| `BackendServiceDown` | `up{job="backend"} == 0` | 10s | Prometheus cannot scrape the backend |
| `HighHttpErrorRate` | `sum(rate(http_requests_total{status=~"5.."}[1m])) / clamp_min(sum(rate(http_requests_total[1m])), 0.001) > 0.05` | 15s | More than 5% of requests are 5xx |

Grafana provisioning (auto-loaded at start, no manual clicks):

- `monitoring/grafana/provisioning/datasources/datasource.yml`: Prometheus data source with uid `prometheus`, URL `http://prometheus:9090`, default.
- `monitoring/grafana/provisioning/dashboards/dashboard.yml`: file provider reading `/var/lib/grafana/dashboards`.
- `monitoring/grafana/dashboards/taskflow-dashboard.json`: dashboard `TaskFlow Overview` with 5 panels:
  1. Request throughput: `sum(rate(http_requests_total[1m]))`
  2. Response latency p95: `histogram_quantile(0.95, sum by (le) (rate(http_request_duration_seconds_bucket[1m])))`
  3. HTTP error rate: `sum(rate(http_requests_total{status=~"5.."}[1m]))`
  4. Host CPU utilization: `100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100)`
  5. Container memory working set: `sum(container_memory_working_set_bytes{container!=""})`

Grafana credentials in compose: `admin` / `admin` (from `GRAFANA_USER` / `GRAFANA_PASS`, defaults in compose).

## Commands and evidence

```bash
docker compose -f monitoring/docker-compose.yml up -d
docker exec ssed-prometheus promtool check config /etc/prometheus/prometheus.yml
docker exec ssed-prometheus promtool check rules /etc/prometheus/alerts.yml
curl -s http://127.0.0.1:9090/api/v1/targets | jq ...
curl -s "http://127.0.0.1:9090/api/v1/rules?type=alert" | jq ...
curl -s -u admin:admin http://127.0.0.1:3000/api/datasources
curl -s -u admin:admin http://127.0.0.1:3000/api/datasources/uid/prometheus/health
curl -s -u admin:admin "http://127.0.0.1:3000/api/search?type=dash-db"
```

- `promtool check config`: SUCCESS, 1 rule file found. `promtool check rules`: SUCCESS, 3 rules found.
- Targets: `backend`, `cadvisor`, `node-exporter`, `prometheus` - all **up**.
- Metrics verified via PromQL: throughput `sum(rate(http_requests_total[5m]))` ~0.45 req/s, 7 series of `http_requests_total`, p95 latency ~0.05 s. Metrics available: `http_requests_total`, `http_request_duration_seconds_*`, `node_cpu_seconds_total`, `container_cpu_usage_seconds_total`, etc.
- Grafana datasource health: `status: OK`, message "Successfully queried the Prometheus API." Dashboard loaded: `TaskFlow Overview` (uid `taskflow-overview`).

## Incident simulation

1. Generated traffic to `http://127.0.0.1/health` and `/api/tasks` so the backend metrics had data.
2. Stopped the backend: `docker stop ssed-backend`.
3. After about 30s, `/api/v1/alerts` showed:
   - `BackendServiceDown | state=firing | TaskFlow backend is down`
   - rules: `HighResponseLatency inactive`, `BackendServiceDown firing`, `HighHttpErrorRate inactive`.
   - App `/health` through Nginx timed out / failed while backend was down.
4. Restored: `docker compose start backend`; waited for healthy; `/health` returned `{"status":"ok","postgres":"ok","redis":"ok"}`; alerts list became empty (resolved).

Full transcript: `evidence/lab6/incident-simulation.log`.

## Verification checks

| Test | Check | Result |
| :--- | :--- | :--- |
| TC6.1 | Prometheus `/-/healthy` and `/-/ready` OK, >= 2 UP targets (4 UP) | PASS |
| TC6.2 | PromQL `up == 1` and app/host telemetry queries return series | PASS |
| TC6.3 | >= 2 alert rules covering latency and downtime; promtool valid | PASS |
| TC6.4 | Grafana health database ok, Prometheus datasource health OK | PASS |
| TC6.5 | Dashboard has >= 4 panels (5) each with non-empty PromQL | PASS |

## Written Question 1: Difference between Prometheus and Grafana

- **Prometheus** is the metrics collection and alerting system. It pulls ("scrapes") metrics from targets at fixed intervals, stores them as time series in its own database, evaluates PromQL queries and alert rules, and sends alerts to Alertmanager.
- **Grafana** is the visualization and dashboard layer. It does not collect metrics itself. It queries data sources such as Prometheus and draws graphs, tables and alerts for humans.

## Written Question 2: How metrics, alerts and dashboards work together

- **Metrics** are numeric time series (for example request count, request duration histogram, CPU usage). The backend exposes `http_requests_total` and `http_request_duration_seconds` at `/metrics`. Node Exporter and cAdvisor expose host and container metrics.
- **Prometheus** scrapes these metrics every 5 seconds. Counters are turned into rates (`rate(...)`) and histograms into percentiles (`histogram_quantile(...)`).
- **Alerts** are PromQL rules evaluated continuously. For example, `up{job="backend"} == 0` becomes `pending`, then `firing` after 10 seconds. `HighResponseLatency` fires when p95 latency stays above 200 ms. This notifies on-call engineers automatically, even before users report a problem.
- **Dashboards** in Grafana show the same metrics over time (throughput, latency, error rate, CPU/memory). When an alert fires, engineers open the dashboard, narrow the time range to the incident, and look at related panels to find the cause (for example latency up but CPU low, or error rate up while `up` went to 0).
- Together: metrics provide the raw signals, alerts detect and notify about bad conditions, and dashboards help diagnose the root cause.
