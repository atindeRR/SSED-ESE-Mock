output "app_url" {
  description = "Local URL for accessing the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Name of the Docker bridge network created by Terraform"
  value       = docker_network.app_net.name
}
