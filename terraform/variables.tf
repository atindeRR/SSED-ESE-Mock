variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "dev"
}

variable "frontend_image" {
  description = "TaskFlow frontend container image"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "TaskFlow backend container image"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "frontend_port" {
  description = "Host port mapped to the Terraform-managed TaskFlow frontend"
  type        = number
  default     = 8088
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
  default     = "taskflow_tf_pass"
}

variable "jwt_secret" {
  description = "JWT signing key for backend"
  type        = string
  sensitive   = true
  default     = "taskflow_tf_local_jwt_signing_key"
}
