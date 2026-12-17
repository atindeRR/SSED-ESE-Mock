# Lab 1 - Multi-Container Networking and Reverse Proxy (Docker Compose + Nginx)

Result: **9/9 PASS** - log: `evidence/lab1/verify-lab1.log`, app test: `evidence/lab1/app-functional-test.log`.

## Implementation

- `backend/Dockerfile`: `FROM node:22.12-alpine`, copies `package.json`, runs `npm install --omit=dev` (no lockfile exists, so `npm ci` cannot be used), copies `src` and `db`, exposes 3000, starts `node src/server.js`.
- `frontend/Dockerfile`: multi-stage build.
  - Stage 1 `FROM node:22.12-alpine AS build`: runs `npm install` and `npm run build` (Vite). Build argument `VITE_APP_VERSION` (default `1.0.0`) sets the visible version badge.
  - Stage 2 `FROM nginx:1.27.3-alpine AS runtime`: installs `curl` for health checks, copies the Vite `dist/` output to `/usr/share/nginx/html`, copies `nginx.conf` to `/etc/nginx/templates/default.conf.template`.
- `frontend/nginx.conf`: Nginx template. The official Nginx entrypoint runs `envsubst`, so `${BACKEND_HOST}` becomes `backend` in Compose and `ssed-backend-svc` in Kubernetes.
  - `/api/` proxies to `http://${BACKEND_HOST}:3000/api/`.
  - `/health` proxies to `http://${BACKEND_HOST}:3000/health`.
  - `/` serves the SPA with `try_files $uri $uri/ /index.html`.
  - All four forwarding headers are set on both proxy locations: `Host $host`, `X-Real-IP $remote_addr`, `X-Forwarded-For $proxy_add_x_forwarded_for`, `X-Forwarded-Proto $scheme`.
- `docker-compose.yml`:
  - Services: `frontend` (port `80:80`), `backend` (no `ports`), `postgres` (no `ports`), `redis` (no `ports`).
  - Top-level network `app-net` with `driver: bridge`; all four services join it.
  - `frontend` has `depends_on: backend: condition: service_healthy`; `backend` waits for healthy `postgres` and `redis`.
  - `restart: unless-stopped` on frontend, backend, postgres, redis.
  - Health checks: frontend `curl /`, backend `wget /health`, postgres `pg_isready`, redis `redis-cli ping`.
  - `postgres` mounts `./backend/db/init.sql` to `/docker-entrypoint-initdb.d/init.sql` and a named volume `postgres_data`.
  - Backend reads `DATABASE_URL`, `REDIS_URL`, `PORT` and JWT secret from `.env` (not tracked).
- `.env` created locally from `.env.example` with a local password and JWT secret (gitignored).

## Commands used

```bash
cp .env.example .env    # then set local password and JWT secret
docker compose config --quiet
docker compose up -d --build
curl -i http://127.0.0.1/
curl http://127.0.0.1/health
docker compose ps
./verify.sh -c verify.env --suite lab1 -v > evidence/lab1/verify-lab1.log 2>&1
```

App test (through Nginx): register, login, create task, list tasks - all HTTP 200/201. The list response showed `"source":"postgres"` on the first call (Redis cache miss) and caches for 30 seconds after that.

## Verification checks

| Test | Check | Result |
| :--- | :--- | :--- |
| TC1.1 | Two Dockerfiles exist and have FROM | PASS |
| TC1.2 | Compose AST: bridge network shared by frontend and backend, depends_on, restart | PASS |
| TC1.3 | Backend publishes zero host ports | PASS |
| TC1.4 | Both containers running with 0 restarts | PASS |
| TC1.5 | Runtime shared non-default bridge network `repo_app-net` | PASS |
| TC1.6 | Frontend resolves `backend` via Docker DNS and connects on TCP 3000 | PASS |
| TC1.7 | Host port 3000 unreachable (backend isolated) | PASS |
| TC1.8 | `nginx -t` valid; all 4 forwarding headers present | PASS |
| TC1.9 | Nginx serves frontend and proxies `/api/` upstream | PASS |

## Written Question 1: Why is a user-defined bridge network preferred over the default bridge network?

- The default `bridge` network only gives containers IP connectivity. Name resolution by container name does not work there without the deprecated `--link` option.
- A user-defined bridge provides automatic DNS resolution. In Compose, the service name `backend` resolves to the backend container's IP inside `app-net`.
- It gives better isolation. Only containers attached to `app-net` can talk to each other. The backend, PostgreSQL and Redis are not reachable from the host or other networks.
- It supports dynamic attach and detach, and provides better control over network configuration.

## Written Question 2: How does Nginx act as a reverse proxy, and why forward original client headers?

Nginx listens on port 80 (the public entry point). It serves static files for `/` and forwards `/api/` and `/health` to the internal backend at `backend:3000`. The backend never needs to be exposed to the host.

Forwarded headers preserve client information that would otherwise be lost because the backend sees Nginx as the client:

- `Host $host`: the original host name the client requested (useful for URL generation and virtual hosts).
- `X-Real-IP $remote_addr`: the real client IP address.
- `X-Forwarded-For $proxy_add_x_forwarded_for`: the chain of proxy IPs and the original client IP.
- `X-Forwarded-Proto $scheme`: whether the original request used HTTP or HTTPS (useful for redirects and secure cookies).

These headers help with logging, access control, rate limiting and correct URL generation in the backend.
