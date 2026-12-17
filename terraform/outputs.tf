output "network_name" {
  description = "Name of the provisioned Docker bridge network"
  value       = docker_network.app_net.name
}

output "app_port" {
  description = "Host port exposed by the TaskFlow frontend container"
  value       = var.frontend_port
}

output "app_url" {
  description = "Localhost access URL for the Terraform-provisioned TaskFlow stack"
  value       = "http://localhost:${var.frontend_port}"
}
