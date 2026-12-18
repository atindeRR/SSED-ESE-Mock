output "app_url" {
  description = "External access URL for the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Name of the provisioned Docker bridge network"
  value       = docker_network.taskflow_net.name
}
