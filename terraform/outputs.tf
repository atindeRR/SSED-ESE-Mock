output "app_url" {
  description = "External HTTP URL for the Terraform-provisioned TaskFlow app"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Dedicated Docker bridge network created by Terraform"
  value       = docker_network.tf_net.name
}

output "frontend_container_name" {
  description = "Name of the Terraform-managed frontend container"
  value       = docker_container.frontend.name
}
