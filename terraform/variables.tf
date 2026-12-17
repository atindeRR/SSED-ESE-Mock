variable "prefix" {
  description = "Resource name prefix for Terraform-provisioned TaskFlow containers"
  type        = string
  default     = "tf-ssed"
}

variable "network_name" {
  description = "Name of the Docker bridge network"
  type        = string
  default     = "tf-ssed-net"
}

variable "frontend_image" {
  description = "Container image for the TaskFlow frontend"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Container image for the TaskFlow backend"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "frontend_port" {
  description = "Host port mapped to the frontend Nginx container"
  type        = number
  default     = 8088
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
