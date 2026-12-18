variable "project_tag" {
  description = "Project identifier label applied to provisioned resources"
  type        = string
  default     = "taskflow-tf"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "localhost-dev"
}

variable "network_name" {
  description = "Docker bridge network name"
  type        = string
  default     = "taskflow-tf-net"
}

variable "frontend_image" {
  description = "Versioned frontend image from local registry"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "frontend_port" {
  description = "Host port mapped to the TaskFlow frontend container"
  type        = number
  default     = 8082
}
