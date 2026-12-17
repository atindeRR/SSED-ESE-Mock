variable "project_name" {
  description = "Prefix for provisioned Docker resources"
  type        = string
  default     = "taskflow-tf"
}

variable "environment_tag" {
  description = "Environment label attached to Terraform-managed containers"
  type        = string
  default     = "lab3-iac"
}

variable "frontend_port" {
  description = "Host port exposed for the Terraform-provisioned frontend container"
  type        = number
  default     = 8088
}

variable "frontend_image" {
  description = "Versioned frontend image reference"
  type        = string
  default     = "ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Versioned backend image reference"
  type        = string
  default     = "ssed-backend:1.0.0"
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
  description = "Optional PostgreSQL password override (auto-generated via random_password if null)"
  type        = string
  default     = null
  sensitive   = true
}

variable "jwt_secret" {
  description = "Optional JWT signing secret override (auto-generated via random_password if null)"
  type        = string
  default     = null
  sensitive   = true
}
