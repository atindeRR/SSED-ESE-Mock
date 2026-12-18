variable "project_name" {
  description = "Base name prefix for provisioned TaskFlow resources"
  type        = string
  default     = "taskflow-tf"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "lab3"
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
  description = "External host port mapped to the frontend Nginx proxy"
  type        = number
  default     = 8082
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "postgres_user" {
  description = "PostgreSQL username"
  type        = string
  default     = "taskflow_user"
}

variable "postgres_password" {
  description = "PostgreSQL password (override via TF_VAR_postgres_password)"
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
