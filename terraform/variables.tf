variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "lab3-iac"
}

variable "frontend_port" {
  description = "Host port mapped to the Terraform-managed TaskFlow frontend"
  type        = number
  default     = 8090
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

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "db_user" {
  description = "PostgreSQL user"
  type        = string
  default     = "taskflow_user"
}

variable "db_password" {
  description = "PostgreSQL password"
  type        = string
  sensitive   = true
  default     = "change_this_db_password"
}

variable "jwt_secret" {
  description = "JWT signing secret for backend"
  type        = string
  sensitive   = true
  default     = "ssed_taskflow_tf_jwt_secret_2026"
}
