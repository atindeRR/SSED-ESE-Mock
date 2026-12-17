# Lab 1: Docker Compose & Nginx Reverse Proxy

## Configuration Files
- `backend/Dockerfile` (`node:22-alpine`, `npm install --omit=dev`, port `4000`)
- `frontend/Dockerfile` (multi-stage: `node:22-alpine` build + `nginx:1.27-alpine` runtime)
- `frontend/nginx.conf` (proxies `/api/` and `/health` to `http://backend:4000` with `Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`)
- `docker-compose.yml` (`postgres:16-alpine`, `redis:7-alpine`, `backend`, `frontend` on `app-net` bridge network)

## Verification Output (`./verify.sh -c verify.env --suite lab1 -v`)
```text
[PASS] TC1.1..TC1.9 — 9 / 9 passed | 18 / 18 points
```

## Screenshots
- `screenshots/Lab1/taskflow_ui.png`
- `screenshots/Lab1/health_endpoint.png`

## Written Answers

**1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
A user-defined bridge network provides automatic embedded DNS resolution so containers communicate using service names (such as `backend`, `postgres`, and `redis`) instead of hardcoded IP addresses. It also provides network isolation so only containers attached to that bridge can communicate with each other, and supports dynamic attachment and custom subnet configuration.

**2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
Nginx listens on host port `80` as the single external entry point, serving static frontend assets from `/usr/share/nginx/html` and proxying `/api/` and `/health` over `app-net` to `http://backend:4000`, keeping the backend, PostgreSQL, and Redis unexposed on the host.
- `Host $host`: Preserves the original `Host` header requested by the client.
- `X-Real-IP $remote_addr`: Forwards the true client IP address.
- `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for logging and auditing.
- `X-Forwarded-Proto $scheme`: Passes the original request protocol (`http` or `https`).
