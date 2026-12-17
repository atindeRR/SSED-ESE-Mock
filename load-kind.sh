#!/usr/bin/env bash
# Pull only the node's platform from the private lab registry.
set -euo pipefail
export MSYS_NO_PATHCONV=1
node=taskflow-control-plane
docker network connect kind local-registry
trap 'docker network disconnect kind local-registry' EXIT
for image in "$@"; do
  docker exec "$node" ctr -n k8s.io images pull --plain-http --platform linux/amd64 "local-registry:5000/$image"
  docker exec "$node" ctr -n k8s.io images tag --force "local-registry:5000/$image" "localhost:5000/$image"
done
