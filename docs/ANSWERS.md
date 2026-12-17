# Written Answers — SSED DevOps Labs

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?

A user-defined bridge network gives built-in Docker DNS. Containers on the same user-defined network resolve each other by service name, so `frontend` can call `http://backend:3000` and the address stays valid when container IPs change. The default `bridge` network has no automatic DNS resolution between containers; it only works with `--link` (deprecated) or manual IP addresses. A user-defined network also isolates the application from unrelated containers on the default bridge, lets you attach and detach containers live, and gives each project its own clean network namespace (`app-net`).

### 2. Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.

Nginx is the single public entry point on port 80. The `frontend` container serves the built React files for `/` and forwards `/api/` and `/health` to the internal `backend:3000` over the Docker network. The backend is never published to the host. Nginx adds proxy headers so the backend can see the real request context:

- `Host` — the hostname the client requested, so generated links and routing are correct.
- `X-Real-IP` — the client's IP address, not the proxy's IP.
- `X-Forwarded-For` — the chain of proxy IPs, used for logging and access control.
- `X-Forwarded-Proto` — the original scheme (`http` or `https`), so the backend knows if the client connection was secure.

## Lab 4: Kubernetes Manifest Fields

- `apiVersion` — the API group and version of the Kubernetes object (for example `apps/v1` for Deployments, `v1` for Services).
- `kind` — the type of object to create (Deployment, Service, ConfigMap).
- `metadata` — identity data such as the object's `name`, `labels`, and optional namespace.
- `spec` — the desired state of the object: replicas, selector, template, ports, and type.
- `replicas` — how many identical Pod copies the Deployment keeps running. The frontend uses 3.
- `selector` — the label query that tells the Deployment which Pods it owns, and which Pods a Service sends traffic to.
- `template` — the Pod blueprint (labels, containers, images, ports, probes) used to create new Pods.
- Service `type` — how the Service is exposed: `ClusterIP` (internal only, used by the backend), `NodePort` (opens a port on every node, used by the frontend), or `LoadBalancer`.
- `port` — the port the Service itself listens on inside the cluster.
- `targetPort` — the port on the Pod container that the Service forwards traffic to.

## Lab 5: Helm Release Lifecycle

Helm stores a release as versioned revisions in Kubernetes Secrets (or ConfigMaps). Each revision is a snapshot of the rendered manifests and values.

- `helm install` renders the chart with the given values, sends the resources to Kubernetes, and records Revision 1 with status `deployed`.
- `helm upgrade` renders the chart with new values (for example `image.tag=2.0.0`), applies the diff, and records Revision 2. With `--atomic`, a failed upgrade rolls back automatically.
- `helm rollback <release> 1` re-applies the manifests from Revision 1. Helm does not delete or overwrite old revisions. It creates a new revision (Revision 3) whose description is "Rollback to 1", so the history stays append-only and auditable. The live image goes back to `1.0.0`.
- `helm uninstall` deletes all resources that belong to the release and marks the release as removed. The release history can be kept or deleted based on flags.

During rollback, revision numbers always increase. Rolling back to Revision 1 does not make Revision 1 current again; it creates a new current revision (Revision 3) with the content of Revision 1.
