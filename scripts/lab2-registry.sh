#!/usr/bin/env bash
set -euo pipefail

# Start local OCI registry on port 5000 if not already running
if ! docker ps -a --format '{{.Names}}' | grep -qx 'local-registry'; then
  docker run -d -p 5000:5000 --restart unless-stopped --name local-registry registry:2
elif ! docker ps --format '{{.Names}}' | grep -qx 'local-registry'; then
  docker start local-registry
fi

# Build and push versioned images (no :latest)
docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend
docker build -t localhost:5000/ssed-backend:1.0.0 ./backend

docker push localhost:5000/ssed-frontend:1.0.0
docker push localhost:5000/ssed-backend:1.0.0

echo "Published images to localhost:5000:"
curl -s http://localhost:5000/v2/_catalog
echo ""
