output "app_url" {
  description = "URL of the provisioned TaskFlow frontend endpoint"
  value       = "http://localhost:${var.host_port}"
}

output "network_name" {
  description = "Name of the provisioned Docker bridge network"
  value       = docker_network.app_net.name
}

output "container_name" {
  description = "Name of the provisioned frontend container"
  value       = docker_container.frontend.name
}
