#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p evidence
case "${1:-}" in
1)
 docker compose up -d --build --wait
 docker compose exec -T frontend nginx -t
 docker compose exec -T frontend nginx -s reload
 curl -fsS --retry 12 --retry-all-errors --retry-delay 3 http://127.0.0.1/health
 ;;
publish)
 docker run -d --name ssed-registry -p 127.0.0.1:5000:5000 registry:2
 docker compose push frontend backend
 exit 0 ;;
2) ;;
3)
 terraform -chdir=terraform fmt
 terraform -chdir=terraform init
 terraform -chdir=terraform plan
 terraform -chdir=terraform apply
 terraform -chdir=terraform output
 terraform -chdir=terraform state list
 terraform -chdir=terraform plan -detailed-exitcode
 ;;
4)
 minikube start -p ssed --driver=docker
 for tier in frontend backend; do minikube -p ssed image load localhost:5000/ssed-$tier:1.0.0; done
 kubectl config use-context ssed
 kubectl create secret generic ssed-env --from-env-file=.env
 kubectl apply -f k8s/
 for tier in postgres redis backend frontend; do kubectl rollout status deployment/ssed-$tier --timeout=180s; done
 kubectl get pods,svc
 ;;
5)
 [[ $(kubectl config current-context) == ssed ]] || exit 1
 helm lint --strict helm/ssed-makeup
 docker build --build-arg VERSION=2.0.0 -t localhost:5000/ssed-frontend:2.0.0 frontend
 docker push localhost:5000/ssed-frontend:2.0.0
 minikube -p ssed image load localhost:5000/ssed-frontend:2.0.0
 helm install ssed-release helm/ssed-makeup -n ssed-demo --create-namespace --wait
 helm upgrade ssed-release helm/ssed-makeup -n ssed-demo --set-string image.tag=2.0.0 --wait
 helm history ssed-release -n ssed-demo
 exit 0 ;;
6)
 docker compose -f docker-compose.yml -f monitor.yml up -d --no-recreate
 docker compose -f docker-compose.yml -f monitor.yml exec -T prometheus promtool check config /etc/prometheus/prometheus.yml
 for i in {1..35}; do curl -fsS http://127.0.0.1/health >/dev/null; sleep 1; done
 ;;
*) echo 'Choose 1, publish, 2, 3, 4, 5 or 6'; exit 2 ;;
esac
bash verify.sh -c verify.env --suite "lab$1" -v --strict 2>&1 | tee "evidence/lab$1.log"
