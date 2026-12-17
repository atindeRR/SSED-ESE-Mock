#!/usr/bin/env bash
set -euo pipefail
test "$(kubectl config current-context)" = minikube
kubectl get namespace taskflow >/dev/null 2>&1 || kubectl create namespace taskflow
for component in backend postgres; do
  keys='^(JWT_SECRET|DATABASE_URL|REDIS_URL)='
  if [[ $component == postgres ]]; then keys='^POSTGRES_'; fi
  grep -E "$keys" .env | kubectl -n taskflow create secret generic "$component-env" \
    --from-env-file=/dev/stdin --dry-run=client -o yaml | kubectl apply -f -
done
kubectl apply -n taskflow -f k8s
kubectl rollout status -n taskflow deployment --timeout=120s
