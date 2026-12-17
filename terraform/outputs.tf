output "app_url" {
  description = "TaskFlow application URL provisioned by Terraform"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network name"
  value       = docker_network.app_net.name
}

output "frontend_container_name" {
  description = "Frontend Nginx container name"
  value       = docker_container.frontend.name
}
