output "app_url" {
  description = "URL of the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "frontend_port" {
  description = "Host port published by the Terraform-managed frontend container"
  value       = var.frontend_port
}

output "network_name" {
  description = "Name of the Terraform-managed Docker bridge network"
  value       = docker_network.app_net.name
}

output "frontend_container_name" {
  description = "Name of the Terraform-managed frontend container"
  value       = docker_container.frontend.name
}

output "backend_container_name" {
  description = "Name of the Terraform-managed backend container"
  value       = docker_container.backend.name
}
