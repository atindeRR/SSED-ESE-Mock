output "app_url" {
  description = "TaskFlow application endpoint"
  value       = "http://localhost:${var.frontend_port}"
}

output "health_endpoint" {
  description = "Backend health endpoint through Nginx"
  value       = "http://localhost:${var.frontend_port}/health"
}

output "network_name" {
  description = "Terraform managed Docker network"
  value       = docker_network.app.name
}

output "frontend_container_id" {
  value = docker_container.frontend.id
}
