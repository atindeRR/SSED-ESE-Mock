#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-1.0.0}"
REGISTRY="${REGISTRY:-localhost:5000}"

if ! docker ps --format '{{.Names}}' | grep -qx 'local-registry'; then
  echo "Starting local OCI registry on ${REGISTRY}..."
  docker run -d -p 5000:5000 --restart unless-stopped --name local-registry registry:2
fi

echo "Building versioned images (${VERSION})..."
docker build -t "${REGISTRY}/ssed-backend:${VERSION}" ./backend
docker build -t "${REGISTRY}/ssed-frontend:${VERSION}" ./frontend

echo "Pushing images to ${REGISTRY}..."
docker push "${REGISTRY}/ssed-backend:${VERSION}"
docker push "${REGISTRY}/ssed-frontend:${VERSION}"

echo "Verifying catalog..."
curl -sS "http://${REGISTRY}/v2/_catalog"
echo ""
