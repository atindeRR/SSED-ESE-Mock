variable "project_name" {
  description = "Base name prefix for Terraform-managed TaskFlow resources"
  type        = string
  default     = "taskflow"
}

variable "frontend_image" {
  description = "Versioned frontend container image"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Versioned backend container image"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "frontend_port" {
  description = "Host port mapped to the Terraform-managed TaskFlow frontend"
  type        = number
  default     = 8088
}

variable "release_stage" {
  description = "Environment label attached to the frontend container"
  type        = string
  default     = "lab3-v2"
}

variable "db_password" {
  description = "PostgreSQL password supplied via TF_VAR_db_password or tfvars"
  type        = string
  sensitive   = true
  default     = "tf_local_dev_pw_123"
}

variable "jwt_secret" {
  description = "JWT signing secret supplied via TF_VAR_jwt_secret or tfvars"
  type        = string
  sensitive   = true
  default     = "tf_local_jwt_secret_123456"
}
