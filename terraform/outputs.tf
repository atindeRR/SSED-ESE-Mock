output "app_url" {
  description = "Local HTTP endpoint for the Terraform-provisioned TaskFlow frontend"
  value       = "http://127.0.0.1:${var.frontend_port}"
}

output "network_name" {
  description = "Dedicated Terraform-managed Docker bridge network"
  value       = docker_network.tf_net.name
}

output "frontend_container_id" {
  description = "Container ID of the TaskFlow frontend"
  value       = docker_container.frontend.id
}
