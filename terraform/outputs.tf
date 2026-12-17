output "app_url" {
  description = "Local endpoint URL for the Terraform-provisioned TaskFlow frontend"
  value       = "http://127.0.0.1:${var.frontend_port}"
}

output "network_name" {
  description = "Name of the Docker bridge network created by Terraform"
  value       = docker_network.taskflow_net.name
}
