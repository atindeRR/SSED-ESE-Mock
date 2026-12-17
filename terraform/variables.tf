variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "dev"
}

variable "frontend_port" {
  description = "Host port exposed for the TaskFlow frontend"
  type        = number
  default     = 8082
}

variable "frontend_image" {
  description = "Docker image for TaskFlow frontend"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Docker image for TaskFlow backend"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "db_user" {
  description = "PostgreSQL username"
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
  description = "JWT signing secret for backend authentication"
  type        = string
  sensitive   = true
  default     = "replace_with_a_long_random_secret"
}
