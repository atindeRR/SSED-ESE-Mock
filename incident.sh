#!/usr/bin/env bash
set -euo pipefail
docker compose -f docker-compose.yml -f monitoring.yml up -d --no-build
sleep 40
for i in {1..100}; do curl -fsS http://localhost/health >/dev/null; done
trap 'docker compose start backend' EXIT
docker compose stop backend
sleep 35
curl -fsS localhost:9090/api/v1/alerts | tee incident.json | jq -e '.data.alerts[] | select(.labels.alertname=="BackendDown" and .state=="firing")'
