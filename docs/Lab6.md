# Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

## Configuration Files
- `monitoring/prometheus.yml` (scrapes `prometheus`, `backend:4000`, `node-exporter:9100`, `cadvisor:8080`)
- `monitoring/alerts.yml` (`TaskFlowHighLatency`, `TaskFlowBackendDown`, `TaskFlowHighErrorRate`, validated via `promtool check rules`)
- `monitoring/docker-compose.yml` (Prometheus `:9090`, Grafana `:3000`, Node Exporter `:9100`, cAdvisor `:8085`)
- `monitoring/grafana/provisioning/` & `monitoring/grafana/dashboards/taskflow-dashboard.json` (5 PromQL panels)

## Verification Output (`./verify.sh -c verify.env --suite lab6 -v`)
```text
[PASS] TC6.1..TC6.5 — 5 / 5 passed | 17 / 17 points
```

## Screenshots
- `screenshots/Lab6/prometheus_targets.png`
- `screenshots/Lab6/prometheus_alerts.png`
- `screenshots/Lab6/grafana_dashboard.png`

## Written Answers

**1. Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
- **Prometheus:** Responsible for scraping HTTP `/metrics` endpoints, storing time-series metrics in its TSDB, executing PromQL queries, and evaluating alerting rules (`pending` / `firing` states).
- **Grafana:** Responsible for connecting to data sources like Prometheus and visualizing time-series telemetry through interactive dashboards and panels.

**2. Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
- **Metrics** continuously capture quantitative health signals such as request throughput, latency histograms, and HTTP status counts.
- **Alerts** evaluate threshold rules over those metrics (for example, elevated latency or `up == 0`) and transition to `firing` to notify operators when SLOs degrade.
- **Dashboards** allow engineers to correlate latency spikes and error rates against CPU and memory utilization over time to diagnose the root cause and confirm recovery.
