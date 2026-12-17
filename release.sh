#!/usr/bin/env bash
set -euo pipefail
chart=helm/ssed-makeup
helm lint --strict "$chart"
image=localhost:5000/ssed-frontend:2.0.0
docker build --build-arg VERSION=2.0.0 -t "$image" frontend
docker push "$image"
bash load-kind.sh ssed-frontend:2.0.0
kubectl get namespace taskflow-release || kubectl create namespace taskflow-release
release() { helm "$1" ssed-release -n taskflow-release "${@:2}"; }
check() {
  release history
  kubectl -n taskflow-release exec deploy/ssed-frontend -- wget -qO- http://127.0.0.1/ | grep -F "$1"
}
release install "$chart" --wait
check 1.0.0
release upgrade "$chart" --set-string image.tag=2.0.0 --wait
check 2.0.0
# Simulated failed acceptance test for the v2 banner
release rollback 1 --wait
check 1.0.0
release uninstall --wait
kubectl -n taskflow-release get deploy,pod,svc
