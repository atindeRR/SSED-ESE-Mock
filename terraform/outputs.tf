output "app_url" {
  description = "Endpoint URL for the Terraform-provisioned web container"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Name of the Docker bridge network created by Terraform"
  value       = docker_network.app_net.name
}
