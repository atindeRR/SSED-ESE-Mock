#!/usr/bin/env bash
set -euo pipefail
kind create cluster --name taskflow
kubectl config use-context kind-taskflow
kind load docker-image --name taskflow localhost:5000/ssed-{frontend,backend}:1.0.0
kubectl create secret generic taskflow-env --from-env-file=.env
kubectl apply -f k8s
kubectl rollout status deployment/ssed-frontend --timeout=180s
kubectl get pods
kubectl delete pod "$(kubectl get pod -l app=ssed-frontend -o jsonpath='{.items[0].metadata.name}')"
kubectl rollout status deployment/ssed-frontend
kubectl get pods
kubectl port-forward svc/ssed-frontend-svc 8081:80 &
pid=$!
trap 'kill "$pid"' EXIT
sleep 3
curl -fsS http://localhost:8081/health
