output "app_url" {
  description = "Localhost URL to access the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Provisioned Docker bridge network name"
  value       = docker_network.taskflow_net.name
}

output "container_id" {
  description = "ID of the provisioned TaskFlow frontend container"
  value       = docker_container.taskflow_frontend.id
}
