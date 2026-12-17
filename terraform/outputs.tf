output "app_url" {
  description = "Endpoint URL for the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network managed by Terraform"
  value       = docker_network.taskflow_tf_net.name
}
