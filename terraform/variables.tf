variable "frontend_port" {
  description = "Host port exposed for the Terraform-managed TaskFlow frontend"
  type        = number
  default     = 8082
}

variable "environment_label" {
  description = "Environment label attached to Terraform-managed Docker resources"
  type        = string
  default     = "lab3-v2"
}
