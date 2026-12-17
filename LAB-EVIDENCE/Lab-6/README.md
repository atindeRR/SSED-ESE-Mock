# Lab 6 Evidence — Observability, Alerting & Dashboards (Prometheus & Grafana)

## 1. Configuration Files
- `./monitoring/prometheus.yml` — Scrapes `prometheus` (`localhost:9090`), `taskflow-backend` (`backend:3000/metrics`), `node-exporter` (`node-exporter:9100`), and `cadvisor` (`cadvisor:8080`).
- `./monitoring/alerts.yml` — Defines 3 alerting rules: `HighRequestLatency` (p95 > 0.5s), `TaskFlowBackendDown` (`up{job="taskflow-backend"} == 0`), and `HighHttp5xxErrorRate` (`http_requests_total{status=~"5.."}`).
- `./monitoring/docker-compose.monitoring.yml` — Deploys Prometheus (`9090`), Grafana (`3000`), Node Exporter (`9100`), and cAdvisor (`8085`) on `dev_endsem_app-net`.
- `./monitoring/grafana/provisioning/` & `./monitoring/grafana/dashboards/taskflow-dashboard.json` — Provisions Prometheus datasource (`prometheus-ds`) and a 4-panel dashboard (`HTTP Request Throughput`, `HTTP Response Latency p95`, `HTTP 5xx Error Rate`, `Host CPU & Memory Utilization`).

## 2. Commands Executed
```bash
docker compose -f monitoring/docker-compose.monitoring.yml up -d --build
./verify.sh -c verify.env --suite lab6 --strict -v
```

## 3. Incident Simulation Evidence
1. **Before Incident:** All 4 Prometheus targets (`cadvisor`, `node-exporter`, `prometheus`, `taskflow-backend`) reported `up`.
2. **Simulated Outage (`docker stop dev_endsem-backend-1`):** `TaskFlowBackendDown` transitioned to `pending` in Prometheus `/api/v1/alerts`.
3. **Recovery (`docker start dev_endsem-backend-1`):** All 4 targets returned to `up`.

## 4. Verification Output (`--suite lab6 --strict -v`)
- `TC6.1` PASS (3/3 pts): Prometheus healthy & scraping >=2 UP targets
- `TC6.2` PASS (3/3 pts): PromQL queries return active app/host telemetry vectors
- `TC6.3` PASS (4/4 pts): Prometheus alert rules cover latency & downtime/error rates
- `TC6.4` PASS (3/3 pts): Grafana healthy with verified Prometheus datasource (`uid=prometheus-ds`)
- `TC6.5` PASS (4/4 pts): Grafana custom dashboard `'TaskFlow Observability Dashboard'` (4 panels, 5 active PromQL expressions)
- **Score:** 5/5 PASS (17/17 points, 100%)

## 5. Written Question Answers
1. **Prometheus vs. Grafana:**
   - **Prometheus** is a time-series metrics collection, storage (TSDB), PromQL query engine, and alerting evaluation system that actively scrapes `/metrics` endpoints on a configured interval.
   - **Grafana** is a visualization and dashboarding platform that queries data sources (such as Prometheus) via PromQL to render time-series graphs, tables, and operational dashboards.
2. **How Metrics, Alerts, and Dashboards Work Together:**
   - **Metrics** continuously capture quantitative system behavior (e.g., `http_requests_total`, `http_request_duration_seconds_bucket`, `up`).
   - **Alerts** evaluate threshold/rate expressions over those metrics (e.g., p95 latency > 0.5s or `up == 0`) to detect anomalies and notify operators promptly.
   - **Dashboards** correlate throughput, latency, error rates, and CPU/memory utilization side-by-side so engineers can diagnose the root cause of an alert during an incident.
