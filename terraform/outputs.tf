output "app_url" {
  description = "HTTP endpoint exposed by the Terraform-managed web container"
  value       = "http://localhost:${var.host_port}"
}

output "network_name" {
  description = "Provisioned Docker bridge network"
  value       = docker_network.taskflow_tf_net.name
}
