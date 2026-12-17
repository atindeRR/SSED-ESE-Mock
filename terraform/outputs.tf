output "app_url" {
  description = "Localhost URL to access the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network created by Terraform"
  value       = docker_network.taskflow_net.name
}

output "frontend_container_name" {
  description = "Name of the provisioned frontend container"
  value       = docker_container.frontend.name
}

output "backend_container_name" {
  description = "Name of the provisioned backend container"
  value       = docker_container.backend.name
}
