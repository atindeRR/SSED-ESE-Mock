variable "network_name" {
  description = "Name of the isolated Docker bridge network"
  type        = string
  default     = "ssed-antigravity-tf-net"
}

variable "container_name" {
  description = "Name of the Terraform-managed TaskFlow container"
  type        = string
  default     = "ssed-antigravity-tf-app"
}

variable "app_image" {
  description = "Container image to deploy"
  type        = string
  default     = "nginx:1.27-alpine"
}

variable "host_port" {
  description = "Host port mapped to container port 80"
  type        = number
  default     = 8090
}
