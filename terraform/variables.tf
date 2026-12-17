variable "docker_host" {
  description = "Docker Engine endpoint used by the kreuzwerker/docker provider"
  type        = string
  default     = "npipe:////./pipe/dockerDesktopLinuxEngine"
}

variable "project_name" {
  description = "Prefix for all Terraform-managed TaskFlow resources"
  type        = string
  default     = "ssed-tf"
}

variable "owner" {
  description = "Label value that identifies the owner of the stack"
  type        = string
  default     = "Sunny6ara-Lab3-Updated"
}

variable "frontend_port" {
  description = "Host port for the Terraform-managed TaskFlow frontend (kept separate from Lab 1 port 80)"
  type        = number
  default     = 8090
}

variable "frontend_image" {
  description = "Frontend image loaded from the local registry"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Backend image loaded from the local registry"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "postgres_image" {
  description = "PostgreSQL image"
  type        = string
  default     = "postgres:16-alpine"
}

variable "redis_image" {
  description = "Redis image"
  type        = string
  default     = "redis:7-alpine"
}

variable "db_name" {
  description = "TaskFlow database name"
  type        = string
  default     = "taskflow"
}

variable "db_user" {
  description = "TaskFlow database user"
  type        = string
  default     = "taskflow_user"
}

variable "db_password" {
  description = "Local-only development database password for the Terraform sandbox stack"
  type        = string
  sensitive   = true
  default     = "TaskFlow_TF_Local_Dev_Pass_2026"
}

variable "jwt_secret" {
  description = "Local-only development JWT signing key for the Terraform sandbox stack"
  type        = string
  sensitive   = true
  default     = "TaskFlow_TF_Local_Dev_Jwt_2026_0123456789"
}
