# SSED-ESE-Mock (TaskFlow) — Lab 1 to Lab 4 Written Answers

**Student Details:**
- **Name:** Shashi Ranjan
- **Roll Number:** 202401100400171
- **Branch:** CSE-AIML
- **Section:** C
- **GitHub Username:** `ShashiRanjan123-gif`
- **Docker Hub Username:** `shashi3669`

---

## Lab 1: Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx)

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
- **Automatic DNS Service Discovery:** Containers on a user-defined bridge network (`app-net` in `docker-compose.yml`) resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`) via Docker's embedded DNS server. The default `bridge` network only supports communication by IP address (unless using deprecated `--link`).
- **Network Isolation:** Only containers explicitly attached to the user-defined bridge network can communicate on it, isolating application traffic from unrelated containers running on the default bridge.
- **Dynamic Attach/Detach:** Containers can be connected to or disconnected from user-defined bridge networks at runtime without recreating the container.

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.
- **Reverse Proxy Role:** In `frontend/nginx.conf`, Nginx listens on port `80`, serves the static React/Vite bundle from `/usr/share/nginx/html` for `/`, and terminates external HTTP requests. Requests matching `/api/` and `/health` are proxied internally over `app-net` to `http://backend:3000`, keeping the Express backend, PostgreSQL, and Redis unexposed on host ports.
- **Purpose of Forwarding Headers:**
  - `Host $host`: Preserves the original `Host` header requested by the client so the backend knows the public domain/host.
  - `X-Real-IP $remote_addr`: Passes the actual client IP address instead of the Nginx container's internal IP.
  - `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing, logging, and rate-limiting.
  - `X-Forwarded-Proto $scheme`: Informs the backend whether the original client connection used `http` or `https` (critical for redirects, cookies, and URL generation).

---

## Lab 2: Container Image Publishing & VM Deployment (Local Registry & Local VM)

### Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.
1. **Start/Prepare Registry:** Run a local OCI registry (`docker run -d -p 5000:5000 --name local-registry registry:2`) or use a cloud registry.
2. **Build & Tag with SemVer:** Build images and tag them with explicit semantic versions referencing the registry (`localhost:5000/ssed-frontend:1.0.0` and `localhost:5000/ssed-backend:1.0.0`).
3. **Push Images:** Push the tagged images to the registry (`docker push localhost:5000/ssed-frontend:1.0.0` and `docker push localhost:5000/ssed-backend:1.0.0`).
4. **Provision & Harden VM:** Launch the Ubuntu VM (`192.168.56.10`), install Docker, configure `ufw` to allow only `OpenSSH` and `80/tcp`, and add the host registry address (`192.168.56.1:5000`) to `/etc/docker/daemon.json` under `insecure-registries`.
5. **Pull & Run on VM:** Create an isolated Docker bridge network (`taskflow-net`), pull the images from `192.168.56.1:5000`, start `postgres` and `redis` without host port mappings, start `backend` internally on `taskflow-net`, and start `frontend` publishing `-p 80:80`.
6. **Verify:** Confirm `http://192.168.56.10` serves the frontend and `/health` returns `{"status":"ok","postgres":"ok","redis":"ok"}`, while restricted ports (`3000,3001,5432,6379`) remain closed.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
- **Declarative Provisioning:** In `.tf` files (`terraform/main.tf`, `variables.tf`, `outputs.tf`), you declare the desired end state of resources (`docker_network`, `docker_container`) rather than imperative step-by-step commands. Terraform computes the dependency graph and determines what to create, update, or destroy to reach that state.
- **Role of Providers:** Providers (such as `kreuzwerker/docker`) are plugins that translate Terraform's declarative resource definitions into API calls against the target platform (Docker Engine, cloud APIs, etc.).
- **Role of State File (`terraform.tfstate`):** The state file maps HCL resource definitions to real-world resource IDs and attributes, tracks dependencies, and enables drift detection and idempotent plans.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
- **`terraform init`:** Initializes the working directory, downloads the required provider plugins (`kreuzwerker/docker`), and sets up the backend and `.terraform.lock.hcl`.
- **`terraform plan`:** Refreshes state against live infrastructure, compares it with the `.tf` configuration, and outputs an execution plan showing additions, changes, or deletions without modifying anything (returning exit code `0` when there is zero drift).
- **`terraform apply`:** Executes the planned API calls in dependency order to create, update, or replace resources and updates `terraform.tfstate` and outputs (`app_url`, `network_name`).
- **`terraform destroy`:** Tears down all resources tracked in the state file in reverse dependency order (`frontend` → `backend` → `postgres`/`redis` → `app_net`), leaving 0 managed resources in state.

---

## Lab 4: Container Orchestration with Kubernetes (Deployment & Service)

### Explain the exact purpose of the following fields in your manifests:
- **`apiVersion`:** Specifies the Kubernetes API group and version for the resource schema (e.g., `apps/v1` for Deployments, `v1` for Services, ConfigMaps, and Secrets).
- **`kind`:** Defines the Kubernetes object type being declared (e.g., `Deployment`, `Service`, `ConfigMap`, `Secret`).
- **`metadata`:** Holds identifying information for the object, such as `name`, `namespace`, and `labels`.
- **`spec`:** Defines the desired state and configuration of the resource (replicas, pod template, service ports, selectors).
- **`replicas`:** Specifies the desired number of identical Pod instances maintained by a Deployment's ReplicaSet (set to `3` for `ssed-frontend`).
- **`selector`:** Defines label-matching rules (`matchLabels` in Deployments, `selector` in Services) used to identify which Pods are managed by the Deployment or targeted by the Service.
- **`template`:** The Pod specification blueprint inside a Deployment used to create or recreate Pods, including Pod labels and container specs (`image`, `ports`, `env`, probes).
- **Service `type`:** Determines how the Service is exposed (`ClusterIP` for internal cluster-only communication like `ssed-backend-svc`, `postgres`, and `redis`; `NodePort` for external exposure on port `30080` for `ssed-frontend-svc`).
- **`port`:** The port number on which the Kubernetes Service itself listens for incoming traffic (e.g., `80` on `ssed-frontend-svc`, `3000` on `ssed-backend-svc`).
- **`targetPort`:** The port number inside the backing Pod container to which the Service forwards traffic (e.g., `80` for Nginx in `ssed-frontend`, `3000` for Express in `ssed-backend`).
