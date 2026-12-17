output "app_url" {
  description = "Local endpoint for the TaskFlow frontend"
  value       = "http://localhost:${var.app_port}"
}

output "app_port" {
  description = "Host port published by the TaskFlow frontend container"
  value       = var.app_port
}

output "network_name" {
  description = "User-defined bridge network created by Terraform"
  value       = docker_network.taskflow_net.name
}

output "container_names" {
  description = "Names of the provisioned application containers"
  value = [
    docker_container.frontend.name,
    docker_container.backend.name,
    docker_container.postgres.name,
    docker_container.redis.name,
  ]
}
