variable "docker_host" {
  description = "Docker daemon socket or pipe URI (null uses local environment default)"
  type        = string
  default     = null
}

variable "project_name" {
  description = "Resource prefix and label identifier"
  type        = string
  default     = "tf-taskflow"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "local"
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
  description = "Host port mapped to Nginx frontend container port 80"
  type        = number
  default     = 8082
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "postgres_user" {
  description = "PostgreSQL user name"
  type        = string
  default     = "taskflow_user"
}

variable "postgres_password" {
  description = "PostgreSQL user password"
  type        = string
  sensitive   = true
  default     = "change_this_db_password"
}

variable "jwt_secret" {
  description = "JWT signing secret for backend API"
  type        = string
  sensitive   = true
  default     = "replace_with_a_long_random_secret"
}
