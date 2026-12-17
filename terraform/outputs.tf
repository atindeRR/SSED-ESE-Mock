output "app_url" {
  description = "Endpoint URL for the Terraform-provisioned TaskFlow application"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Name of the Terraform-managed Docker bridge network"
  value       = docker_network.app_net.name
}
