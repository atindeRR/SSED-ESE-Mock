#!/usr/bin/env bash
# Lab 2: start local registry, build versioned images and push them.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REGISTRY="${REGISTRY:-localhost:5000}"
TAG_V1="${TAG_V1:-1.0.0}"
TAG_V2="${TAG_V2:-2.0.0}"

if [[ "$(docker inspect -f '{{.State.Running}}' local-registry 2>/dev/null || true)" != "true" ]]; then
  docker run -d -p 5000:5000 --name local-registry --restart unless-stopped registry:2
fi

docker build -t "${REGISTRY}/ssed-frontend:${TAG_V1}" --build-arg APP_VERSION="${TAG_V1}" "${ROOT}/frontend"
docker build -t "${REGISTRY}/ssed-backend:${TAG_V1}" "${ROOT}/backend"

docker push "${REGISTRY}/ssed-frontend:${TAG_V1}"
docker push "${REGISTRY}/ssed-backend:${TAG_V1}"

# Version 2.0.0 shows a visible UI change (version label in the UI and footer).
docker build -t "${REGISTRY}/ssed-frontend:${TAG_V2}" --build-arg APP_VERSION="${TAG_V2}" "${ROOT}/frontend"
docker push "${REGISTRY}/ssed-frontend:${TAG_V2}"
docker push "${REGISTRY}/ssed-backend:${TAG_V1}" || true
docker tag "${REGISTRY}/ssed-backend:${TAG_V1}" "${REGISTRY}/ssed-backend:${TAG_V2}"
docker push "${REGISTRY}/ssed-backend:${TAG_V2}"

echo "Published ${REGISTRY}/ssed-frontend:{${TAG_V1},${TAG_V2}} and ${REGISTRY}/ssed-backend:{${TAG_V1},${TAG_V2}}"
