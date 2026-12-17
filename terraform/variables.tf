variable "project_prefix" {
  description = "Prefix for dedicated Lab 3 Terraform Docker resources"
  type        = string
  default     = "taskflow-tf"
}

variable "frontend_port" {
  description = "Host port exposed for the Terraform-managed TaskFlow frontend"
  type        = number
  default     = 8088
}

variable "env_label" {
  description = "Environment label attached to managed containers"
  type        = string
  default     = "lab3-iac"
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "postgres_user" {
  description = "PostgreSQL database username"
  type        = string
  default     = "taskflow_user"
}

variable "postgres_password" {
  description = "PostgreSQL database password (passed via TF_VAR_postgres_password)"
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "JWT signing secret (passed via TF_VAR_jwt_secret)"
  type        = string
  sensitive   = true
}
