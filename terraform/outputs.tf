
output "app_url" {
  description = "TaskFlow application access URL"
  value       = "http://127.0.0.1:${var.frontend_port}"
}

output "network_name" {
  value = docker_network.app_network.name
}

output "container_names" {
  value = [
    docker_container.frontend.name,
    docker_container.backend.name,
    docker_container.postgres.name,
    docker_container.redis.name
  ]
}
