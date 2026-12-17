# Lab 1 Evidence: Docker Compose, Containerization, Networking, and Nginx Reverse Proxy

**Status:** Completed and Verified (9/9 Passed, 18/18 Points, 100%)

## Configuration File References
- [backend/Dockerfile](../../backend/Dockerfile)
- [frontend/Dockerfile](../../frontend/Dockerfile)
- [frontend/nginx.conf](../../frontend/nginx.conf)
- [docker-compose.yml](../../docker-compose.yml)

## Commands Executed
```powershell
docker compose up -d --build
docker compose ps
docker compose logs --tail=20
```
Verification command:
```bash
bash verify.sh -c verify.env --suite lab1 --strict -v
```

## Actual Verification Results
- **Run ID:** `ssed-verify-20261217-204806`
- **Passed:** 9 | **Failed:** 0 | **Skipped:** 0
- **Score:** 18 / 18 points (100%)
  - `TC1.1`: PASS (2/2) — Dockerfiles exist for frontend/backend & pass syntax audit (pinned base images `node:20.18.1-alpine`, `nginx:1.27-alpine`)
  - `TC1.2`: PASS (3/3) — Compose AST: shared user-defined bridge `app-net`, `depends_on` & `restart` verified
  - `TC1.3`: PASS (2/2) — Compose AST: backend publishes zero external host ports
  - `TC1.4`: PASS (2/2) — Runtime: frontend & backend containers running with 0 restarts
  - `TC1.5`: PASS (2/2) — Runtime: containers share non-default custom bridge network `dev_endsem_app-net`
  - `TC1.6`: PASS (2/2) — Runtime: internal DNS resolves `backend` & TCP:3000 connects
  - `TC1.7`: PASS (1/1) — Security: backend port 3000 confirmed unreachable from host
  - `TC1.8`: PASS (2/2) — Nginx syntax valid & all 4 forwarding headers present
  - `TC1.9`: PASS (2/2) — Nginx live HTTP proxy serves frontend & forwards `/api/` upstream

## Screenshot Checklist
- [ ] `docker compose ps` showing all 4 containers healthy/running
- [ ] Browser showing TaskFlow UI at `http://localhost`
- [ ] Terminal showing `verify.sh --suite lab1 --strict -v` 18/18 PASS

## Written Answers (Simple English)

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
A user-defined bridge network provides **automatic built-in DNS resolution** by container or service name (for example, `frontend` can reach `backend:3000`, `postgres:5432`, and `redis:6379` by name instead of fragile IP addresses). On the default `bridge` network, containers can only communicate by IP address unless legacy `--link` flags are used. User-defined bridge networks also provide **better isolation**, because only containers explicitly attached to that network can communicate with each other.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
In this setup, Nginx listens on port `80` and acts as the **single public entry point** for TaskFlow:
- Requests to `/` serve the static React production build.
- Requests to `/api/` and `/health` are proxied internally over the `app-net` bridge network to `http://backend:3000`, keeping the backend, PostgreSQL, and Redis unexposed on the host.

Purpose of forwarding the 4 client headers:
- `Host $host`: Tells the backend the original domain/host name requested by the client.
- `X-Real-IP $remote_addr`: Passes the actual client IP address instead of the Nginx container's internal IP.
- `X-Forwarded-For $proxy_add_x_forwarded_for`: Preserves the full chain of client and proxy IP addresses for logging, rate-limiting, and auditing.
- `X-Forwarded-Proto $scheme`: Tells the backend whether the original request arrived over `http` or `https`.
