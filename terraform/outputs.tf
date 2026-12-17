output "app_url" {
  description = "External URL for the Terraform-provisioned TaskFlow frontend"
  value       = "http://127.0.0.1:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network created by Terraform"
  value       = docker_network.taskflow_net.name
}

output "container_names" {
  description = "Containers provisioned by Terraform"
  value = [
    docker_container.postgres.name,
    docker_container.redis.name,
    docker_container.backend.name,
    docker_container.frontend.name
  ]
}
