variable "name_prefix" {
  description = "Prefix applied to Terraform-managed Docker resources"
  type        = string
  default     = "taskflow-tf"
}

variable "network_name" {
  description = "Docker bridge network name for Terraform stack"
  type        = string
  default     = "taskflow-tf-net"
}

variable "host_port" {
  description = "Host port exposed for the Terraform web container"
  type        = number
  default     = 8090
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "lab3-local"
}
