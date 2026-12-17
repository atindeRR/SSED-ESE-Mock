variable "project_name" {
  description = "Prefix for Terraform-managed TaskFlow resources"
  type        = string
  default     = "tf-taskflow"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "lab3"
}

variable "frontend_port" {
  description = "Host port mapped to the Terraform-managed frontend container"
  type        = number
  default     = 8080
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
}

variable "jwt_secret" {
  description = "JWT signing secret"
  type        = string
  sensitive   = true
}
