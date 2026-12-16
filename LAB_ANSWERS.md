# SSED ESE Mock — Written Lab Answers

## Lab 1: Docker Compose and Nginx

### Q1. Why is a user-defined bridge network preferred over the default bridge network?

A user-defined bridge network provides automatic DNS resolution between containers using their service or container names. It also provides better network isolation and allows containers belonging to the same network to communicate without exposing their ports publicly. This makes multi-container applications easier to manage and more secure.

### Q2. How does Nginx act as a reverse proxy, and what is the purpose of forwarding headers?

Nginx acts as a reverse proxy by receiving client requests and forwarding them to the backend application. In this project, it serves the frontend and forwards API requests to the backend on port 3000.

Forwarding headers preserve the original client information:
- `Host`: Original requested hostname.
- `X-Real-IP`: Original client IP address.
- `X-Forwarded-For`: Client and proxy IP chain.
- `X-Forwarded-Proto`: Original request protocol, HTTP or HTTPS.

## Lab 2: Container Registry and VM Deployment

### Q1. Explain the steps required to move a locally built container image to a running state on a remote VM.

1. Build the application Docker images on the local machine.
2. Tag the images with the registry address and version.
3. Push the images to a container registry.
4. Configure the remote VM to access the registry.
5. Pull the required images onto the VM.
6. Configure environment variables, networking and application dependencies.
7. Start the containers using Docker or Docker Compose.
8. Verify that the application is accessible through the VM's public web endpoint.

## Lab 3: Terraform

### Q1. How does Terraform support declarative infrastructure provisioning? Explain providers and the state file.

Terraform uses configuration files to describe the desired infrastructure. It compares the desired configuration with the current infrastructure and determines what changes are required.

A provider is a plugin that allows Terraform to interact with a platform or service, such as Docker or a cloud provider.

The state file records the resources managed by Terraform and their attributes. Terraform uses this state to track infrastructure and identify changes.

### Q2. Explain the four core Terraform lifecycle stages.

- **Init:** Initializes the working directory and downloads required provider plugins.
- **Plan:** Compares the configuration with the current state and displays the proposed changes.
- **Apply:** Executes the planned changes and creates or updates infrastructure.
- **Destroy:** Removes infrastructure resources managed by the configuration.

## Lab 4: Kubernetes

### Q1. Explain the purpose of the Kubernetes manifest fields.

- **apiVersion:** Specifies the Kubernetes API version used by the resource.
- **kind:** Specifies the resource type, such as Deployment or Service.
- **metadata:** Contains resource information such as its name and labels.
- **spec:** Defines the desired state of the resource.
- **replicas:** Specifies the desired number of Pod instances.
- **selector:** Identifies the Pods managed by a Deployment or targeted by a Service.
- **template:** Defines the Pod configuration that the Deployment creates.
- **Service type:** Determines how the application is exposed, such as ClusterIP or NodePort.
- **port:** Specifies the port exposed by the Service.
- **targetPort:** Specifies the port on the destination Pod to which traffic is forwarded.

## Lab 5: Helm

### Q1. Explain how Helm manages application releases and revision numbering.

Helm packages Kubernetes resources into reusable charts.

- **Install:** Creates a new application release and records its first revision.
- **Upgrade:** Applies updated chart values or templates and creates a new revision.
- **Rollback:** Restores the configuration of an earlier revision.
- **Uninstall:** Removes the resources managed by the release.

A rollback does not overwrite an earlier revision. It creates a new revision. For example, installing creates revision 1, upgrading creates revision 2, and rolling back to revision 1 creates revision 3.

## Lab 6: Prometheus and Grafana

### Q1. Differentiate between Prometheus and Grafana.

Prometheus is a monitoring and metrics collection system. It scrapes metrics from configured targets, stores time-series data and evaluates alerting rules. It supports querying metrics using PromQL.

Grafana is a visualization and dashboard platform. It connects to data sources such as Prometheus and presents metrics through dashboards, graphs and panels.

### Q2. Explain how metrics, alerts and dashboards help detect and diagnose production issues.

Metrics provide numerical information about application and infrastructure performance, such as request latency, request rate, CPU usage and memory usage.

Prometheus continuously collects these metrics and evaluates alerting rules. When a defined condition is met, an alert can become pending or firing.

Grafana dashboards visualize the collected metrics. Engineers can use the graphs and panels to identify performance changes, investigate failures and understand the possible cause of an incident.
