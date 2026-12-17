# Lab 3 — Access endpoints exposed by the provisioned infrastructure.

output "app_url" {
  description = "URL where the Terraform-provisioned TaskFlow container is reachable"
  value       = "http://localhost:8090"
}

output "container_ip" {
  description = "Internal bridge-network IP of the TaskFlow web container"
  value       = docker_container.taskflow_web.network_data[0].ip_address
}
