variable "project_name" {
  description = "Prefix for Terraform-managed TaskFlow resources"
  type        = string
  default     = "taskflow-tf"
}

variable "environment_label" {
  description = "Environment label applied to managed resources"
  type        = string
  default     = "lab3-iac"
}

variable "frontend_port" {
  description = "Host port exposed by the Terraform-provisioned frontend"
  type        = number
  default     = 8088
}

variable "frontend_image" {
  description = "Frontend Docker image"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Backend Docker image"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "postgres_image" {
  description = "PostgreSQL Docker image"
  type        = string
  default     = "postgres:16-alpine"
}

variable "redis_image" {
  description = "Redis Docker image"
  type        = string
  default     = "redis:7-alpine"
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
  description = "PostgreSQL password"
  type        = string
  sensitive   = true
  default     = "tf_local_db_pass"
}

variable "jwt_secret" {
  description = "JWT signing secret for backend"
  type        = string
  sensitive   = true
  default     = "tf_local_jwt_secret"
}
