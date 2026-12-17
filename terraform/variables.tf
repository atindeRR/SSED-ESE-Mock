variable "project_name" {
  description = "Prefix applied to Terraform-managed Docker resources"
  type        = string
  default     = "taskflow"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "local-iac"
}

variable "frontend_image" {
  description = "Versioned frontend container image"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Versioned backend container image"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "frontend_port" {
  description = "Host port mapped to the frontend Nginx container"
  type        = number
  default     = 8082
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "db_user" {
  description = "PostgreSQL user name"
  type        = string
  default     = "taskflow_user"
}

variable "db_password" {
  description = "PostgreSQL password (override via TF_VAR_db_password)"
  type        = string
  sensitive   = true
  default     = "change_this_db_password"
}

variable "jwt_secret" {
  description = "JWT signing secret (override via TF_VAR_jwt_secret)"
  type        = string
  sensitive   = true
  default     = "replace_with_a_long_random_secret"
}
