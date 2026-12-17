output "app_url" {
  description = "External access URL for Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network name"
  value       = docker_network.app_net.name
}
