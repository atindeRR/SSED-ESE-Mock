variable "environment" {
  description = "Deployment environment label applied to provisioned resources"
  type        = string
  default     = "lab3-verified"
}

variable "frontend_port" {
  description = "Host port exposed for the Terraform-managed TaskFlow frontend"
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

variable "frontend_image" {
  description = "Versioned frontend Docker image"
  type        = string
  default     = "ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Versioned backend Docker image"
  type        = string
  default     = "ssed-backend:1.0.0"
}
