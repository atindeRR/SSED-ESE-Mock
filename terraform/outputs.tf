output "app_url" {
  description = "Access URL for the Terraform-managed container"
  value       = "http://localhost:${var.host_port}"
}

output "network_name" {
  description = "Docker network provisioned by Terraform"
  value       = docker_network.app_net.name
}

output "container_name" {
  description = "Docker container provisioned by Terraform"
  value       = docker_container.app.name
}
