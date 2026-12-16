variable "docker_host" {
  description = "Docker daemon endpoint used by the provider"
  type        = string
  default     = "npipe:////./pipe/dockerDesktopLinuxEngine"
}

variable "frontend_image" {
  description = "Frontend container image"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Backend container image"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "host_port" {
  description = "Host port exposed by the provisioned frontend container"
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
  default     = "change_this_db_password"
  sensitive   = true
}

variable "jwt_secret" {
  description = "JWT signing secret (override via TF_VAR_jwt_secret)"
  type        = string
  default     = "replace_with_a_long_random_secret"
  sensitive   = true
}

variable "project_labels" {
  description = "Labels applied to every provisioned resource"
  type        = map(string)
  default = {
    project     = "taskflow"
    course      = "AI316B"
    environment = "lab3"
    managed_by  = "terraform"
  }
}
