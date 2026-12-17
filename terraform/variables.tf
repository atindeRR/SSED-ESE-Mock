variable "network_name" {
  description = "Docker bridge network name for TaskFlow"
  type        = string
  default     = "tf-app-net"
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

variable "frontend_port" {
  description = "Host port exposed for TaskFlow frontend"
  type        = number
  default     = 8080
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "postgres_user" {
  description = "PostgreSQL user"
  type        = string
  default     = "taskflow_user"
}

variable "postgres_password" {
  description = "PostgreSQL password (provide via TF_VAR_postgres_password)"
  type        = string
  sensitive   = true
  default     = "change_this_db_password"
}

variable "jwt_secret" {
  description = "JWT signing secret (provide via TF_VAR_jwt_secret)"
  type        = string
  sensitive   = true
  default     = "replace_with_a_long_random_secret"
}
