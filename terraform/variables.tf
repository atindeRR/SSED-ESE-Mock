variable "project_name" {
  description = "Project prefix for Terraform-managed Docker resources"
  type        = string
  default     = "taskflow-tf"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "dev"
}

variable "network_name" {
  description = "Name of the Terraform-managed Docker bridge network"
  type        = string
  default     = "taskflow-tf-net"
}

variable "frontend_image" {
  description = "Versioned frontend container image"
  type        = string
  default     = "localhost:5050/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Versioned backend container image"
  type        = string
  default     = "localhost:5050/ssed-backend:1.0.0"
}

variable "postgres_image" {
  description = "Pinned PostgreSQL image"
  type        = string
  default     = "postgres:16-alpine"
}

variable "redis_image" {
  description = "Pinned Redis image"
  type        = string
  default     = "redis:7-alpine"
}

variable "frontend_port" {
  description = "Host port exposed by Terraform-managed Nginx frontend"
  type        = number
  default     = 8089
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
