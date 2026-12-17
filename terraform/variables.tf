variable "postgres_password" {
  description = "Password for the provisioned PostgreSQL instance."
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "Signing secret for TaskFlow access tokens."
  type        = string
  sensitive   = true
}

variable "frontend_port" {
  description = "Loopback port for the Terraform-managed frontend."
  type        = number
  default     = 8083
}

variable "environment_label" {
  description = "Frontend environment label used for the planned-change exercise."
  type        = string
  default     = "lab3"
}
