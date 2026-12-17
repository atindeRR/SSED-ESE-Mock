output "app_url" {
  description = "External URL for the TaskFlow application provisioned by Terraform"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network created for TaskFlow"
  value       = docker_network.taskflow_net.name
}
