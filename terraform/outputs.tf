output "app_url" {
  description = "HTTP endpoint for the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network created by Terraform"
  value       = docker_network.taskflow_net.name
}
