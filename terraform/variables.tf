variable "project_name" {
  description = "Project prefix for provisioned Docker resources"
  type        = string
  default     = "taskflow-tf"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "local-iac"
}

variable "frontend_port" {
  description = "Host port mapped to the TaskFlow Nginx frontend container"
  type        = number
  default     = 8088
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
  description = "JWT signing secret for TaskFlow backend"
  type        = string
  sensitive   = true
  default     = "taskflow_terraform_jwt_secret_change_me"
}
