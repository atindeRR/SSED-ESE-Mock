output "app_url" {
  description = "Access URL for the Terraform-provisioned TaskFlow frontend"
  value       = "http://127.0.0.1:${var.frontend_port}"
}

output "network_name" {
  description = "Docker network created by Terraform"
  value       = docker_network.tf_net.name
}
