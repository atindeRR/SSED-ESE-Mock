# TaskFlow — MSE-2 Docker, CI/CD & Kubernetes Deployment

* **Course:** Software Engineering and DevOps (MSE-2 & Kubernetes)
* **Base Application:** TaskFlow (React + Vite frontend, Express backend, PostgreSQL, Redis)

---

## 1. Project Setup Instructions

1. Ensure **Docker** (with Docker Compose v2), **kubectl**, and either **Minikube** or **Kind** are installed.
2. Create your local `.env` file from `.env.example` (never commit `.env`):
   ```bash
   cp .env.example .env
   ```
3. Review `.env` and update `POSTGRES_PASSWORD` and `JWT_SECRET` as needed.

---

## 2. Frontend and Backend Dockerfile Details

### Frontend (`frontend/Dockerfile`)
* **Builder stage (`node:20-alpine`):** Installs dependencies via `npm install` (no lockfile in starter repo) and builds the React production bundle (`npm run build`).
* **Runtime stage (`nginx:1.27-alpine`):** Copies `dist/` to `/usr/share/nginx/html`, uses `frontend/nginx.conf.template` at `/etc/nginx/templates/default.conf.template` to proxy `/api/` and `/health` to `http://${BACKEND_HOST}:${BACKEND_PORT}` (defaulting to `backend:3000` for Docker Compose, and set to `ssed-backend-svc:3000` in Kubernetes), and exposes port `80`.

### Backend (`backend/Dockerfile`)
* **Base image (`node:20-alpine`):** Installs production dependencies via `npm install --omit=dev`, copies `src/`, runs as non-root user `node`, exposes port `3000`, and starts with `npm start` (`node src/server.js`).

---

## 3. Docker Compose Startup Instructions (`docker-compose.yml`)

`docker-compose.yml` orchestrates **4 services** on a custom bridge network (`app-net`): `postgres`, `redis`, `backend`, and `frontend`.
* `backend` connects to `postgres:5432` and `redis:6379` using service names.
* `postgres_data` provides persistent Docker volume storage for PostgreSQL, initialized with `./backend/db/init.sql`.
* Only `frontend` publishes host port `80:80`; `backend`, `postgres`, and `redis` stay internal to `app-net`.

Start the stack:
```bash
docker compose up -d --build
```

Verify running services and health:
```bash
docker compose ps
curl -fsS http://127.0.0.1/health
```

---

## 4. Docker Hub Build, Tag, and Push Commands

Replace `YOUR_DOCKERHUB_USERNAME` with your Docker Hub username:

```bash
# Log in to Docker Hub
docker login

# Build images
docker build -t YOUR_DOCKERHUB_USERNAME/backend:latest ./backend
docker build -t YOUR_DOCKERHUB_USERNAME/frontend:latest ./frontend

# (Optional) Tag an already-built local image
# docker tag <local-image> YOUR_DOCKERHUB_USERNAME/backend:latest
# docker tag <local-image> YOUR_DOCKERHUB_USERNAME/frontend:latest

# Push images to Docker Hub
docker push YOUR_DOCKERHUB_USERNAME/backend:latest
docker push YOUR_DOCKERHUB_USERNAME/frontend:latest
```

---

## 5. Deployment Compose Instructions (`docker-compose.deploy.yml`)

`docker-compose.deploy.yml` uses the published Docker Hub images (`${DOCKERHUB_USERNAME}/frontend:latest` and `${DOCKERHUB_USERNAME}/backend:latest`) with **no `build:` directives**.

On any clean machine with `docker-compose.deploy.yml` and `backend/db/init.sql`:
```bash
export DOCKERHUB_USERNAME=YOUR_DOCKERHUB_USERNAME
export POSTGRES_PASSWORD=your_secure_password

docker compose -f docker-compose.deploy.yml pull
docker compose -f docker-compose.deploy.yml up -d
```

---

## 6. Required GitHub Actions Secrets

In your GitHub repository, go to **Settings → Secrets and variables → Actions → New repository secret** and add:

| Secret Name | Description |
| :--- | :--- |
| `DOCKERHUB_USERNAME` | Your Docker Hub username |
| `DOCKERHUB_TOKEN` | Your Docker Hub Personal Access Token (Read & Write) |
| `POSTGRES_PASSWORD` | PostgreSQL password used during CI deployment verification |

---

## 7. CI/CD Execution and Verification Instructions

The workflow is defined in `.github/workflows/ci-cd.yml` and runs on pushes to `main` or manual `workflow_dispatch`:
1. Checks out the repository.
2. Sets up Docker Buildx.
3. Authenticates with Docker Hub using `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`.
4. Builds and pushes `backend:latest` and `frontend:latest`.
5. Pulls images with `docker compose -f docker-compose.deploy.yml pull` and starts the stack with `up -d`.
6. Verifies backend health (`http://127.0.0.1/health`) and frontend accessibility (`http://127.0.0.1:80/`).

To verify: push to `main` (or trigger manually in the **Actions** tab) and confirm all 11 stages succeed.

---

## 8. Minikube or Kind Setup Instructions

### Option A: Minikube
```bash
minikube start --driver=docker
minikube image load YOUR_DOCKERHUB_USERNAME/frontend:latest
minikube image load YOUR_DOCKERHUB_USERNAME/backend:latest
```

### Option B: Kind
```bash
kind create cluster --name taskflow
kind load docker-image YOUR_DOCKERHUB_USERNAME/frontend:latest --name taskflow
kind load docker-image YOUR_DOCKERHUB_USERNAME/backend:latest --name taskflow
```

Before applying manifests, update `YOUR_DOCKERHUB_USERNAME` in `k8s/frontend-deployment.yaml` and `k8s/backend-deployment.yaml` (or push images to Docker Hub so the cluster can pull them), and update `k8s/secret.yaml` if needed.

---

## 9. Kubernetes Deployment Commands

```bash
kubectl apply -f ./k8s
kubectl get deployments
kubectl get pods
kubectl get services
```

Expected resources in `default` namespace:
* Deployments: `ssed-frontend` (3/3 Ready), `ssed-backend` (1/1 Ready), `postgres`, `redis`
* Services: `ssed-frontend-svc` (`NodePort` `80:30080`), `ssed-backend-svc` (`ClusterIP` `3000`), `postgres` (`ClusterIP` `5432`), `redis` (`ClusterIP` `6379`)

---

## 10. Kubernetes Service Access Instructions

* **Port-forward (works on Minikube, Kind, Docker Desktop):**
  ```bash
  kubectl port-forward svc/ssed-frontend-svc 8081:80
  ```
  Then open `http://localhost:8081` (or test `curl http://localhost:8081/health`).
* **NodePort (Minikube):**
  ```bash
  minikube service ssed-frontend-svc --url
  ```
  Or access `http://<node-ip>:30080`.

---

## 11. Kubernetes Pod Self-Healing Verification Commands

1. List running frontend Pods:
   ```bash
   kubectl get pods -l app=ssed-frontend
   ```
2. Delete one frontend Pod manually:
   ```bash
   kubectl delete pod <frontend-pod-name>
   ```
3. Watch Kubernetes automatically recreate a replacement Pod to maintain 3 replicas:
   ```bash
   kubectl get pods -l app=ssed-frontend -w
   kubectl get deployment ssed-frontend
   ```

---

## 12. Kubernetes Written-Field Explanations

* **`apiVersion`**: Specifies the version of the Kubernetes API used to create the object (for example, `apps/v1` for Deployments and `v1` for Services, ConfigMaps, and Secrets).
* **`kind`**: Defines the type of Kubernetes resource described by the YAML file, such as `Deployment`, `Service`, `ConfigMap`, or `Secret`.
* **`metadata`**: Holds identifying information about the resource, including its `name`, `namespace`, and `labels` so Kubernetes and other resources can reference it.
* **`spec`**: Describes the desired state of the resource—what Kubernetes should create and maintain (such as container images, ports, replicas, or routing rules).
* **`replicas`**: Sets how many identical Pod copies a Deployment should keep running at all times (e.g., `3` for `ssed-frontend` for high availability).
* **`selector`**: Defines the label query that tells a Deployment or Service which Pods it manages or sends traffic to.
* **`template`**: The Pod blueprint inside a Deployment `spec` containing the Pod's `metadata.labels` and container specifications used whenever Kubernetes creates new Pods.
* **Service `type`**: Controls how the Service is exposed—`ClusterIP` (default, internal cluster access only, used for `ssed-backend-svc`) or `NodePort` (exposes a static port on every cluster node for external access, used for `ssed-frontend-svc`).
* **`port`**: The port number on which the Kubernetes Service itself listens for incoming requests from clients or other Services.
* **`targetPort`**: The port number inside the target Pod's container to which the Service forwards incoming traffic (e.g., `80` for Nginx in the frontend, `3000` for Express in the backend).

---

## Requirements Completion Checklist

- [x] `frontend/Dockerfile` (Node.js build + Nginx production server on port 80)
- [x] `backend/Dockerfile` (Node.js production server on port 3000)
- [x] `docker-compose.yml` (4 services: `frontend`, `backend`, `postgres`, `redis`, bridge network, volume, healthchecks)
- [x] Docker Hub build, tag, and push instructions documented
- [x] `docker-compose.deploy.yml` (uses published images, no `build:` directives)
- [x] `.github/workflows/ci-cd.yml` (11-stage CI/CD pipeline using `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `POSTGRES_PASSWORD`)
- [x] `k8s/` manifests (`ssed-frontend` with 3 replicas, `ssed-backend`, `postgres`, `redis`, `ssed-frontend-svc`, `ssed-backend-svc`, ConfigMap, Secret)
- [x] Kubernetes field explanations & verification commands documented
- [ ] Live execution screenshots & credentials (to be completed by student with Docker Hub, GitHub Actions, and local K8s cluster)

---

## Submission-Documentation Template (MSE-2 PDF)

```markdown
# MSE-2 & Kubernetes Submission Report

* **Student Name:** [YOUR NAME]
* **Roll Number / ID:** [YOUR ROLL NUMBER]
* **Course:** Software Engineering and DevOps
* **GitHub Repository URL:** [https://github.com/YOUR_USERNAME/YOUR_REPO]
* **Docker Hub Frontend Image:** [https://hub.docker.com/r/YOUR_DOCKERHUB_USERNAME/frontend]
* **Docker Hub Backend Image:** [https://hub.docker.com/r/YOUR_DOCKERHUB_USERNAME/backend]

## 1. Docker & Docker Compose Verification
* Command run: `docker compose up -d --build`
* Output / Screenshot: [Insert screenshot of `docker compose ps` and TaskFlow UI at `http://localhost`]

## 2. Docker Hub Publishing
* Output / Screenshot: [Insert screenshot of Docker Hub repositories showing `latest` tag]

## 3. Deployment Compose Verification
* Commands run: `docker compose -f docker-compose.deploy.yml pull && docker compose -f docker-compose.deploy.yml up -d`
* Output / Screenshot: [Insert screenshot of running containers and `/health` response]

## 4. GitHub Actions CI/CD Verification
* Secrets configured: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `POSTGRES_PASSWORD`
* Workflow Run Screenshot: [Insert screenshot of `.github/workflows/ci-cd.yml` passing all stages]

## 5. Kubernetes Deployment, Service & Self-Healing Verification
* Commands run:
  * `kubectl apply -f ./k8s`
  * `kubectl get deployments`
  * `kubectl get pods`
  * `kubectl get services`
  * `kubectl delete pod <frontend-pod-name>` (self-healing check)
  * `kubectl port-forward svc/ssed-frontend-svc 8081:80`
* Output / Screenshots: [Insert screenshots of `kubectl get` outputs, Pod recreation, and browser at `http://localhost:8081`]
```
