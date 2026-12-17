output "app_url" {
  description = "External endpoint URL for TaskFlow"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_id" {
  description = "ID of the provisioned Docker bridge network"
  value       = docker_network.app_net.id
}
