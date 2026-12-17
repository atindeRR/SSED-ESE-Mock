output "app_url" {
  description = "Local endpoint URL for the Terraform-provisioned frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network created by Terraform"
  value       = docker_network.app_net.name
}
