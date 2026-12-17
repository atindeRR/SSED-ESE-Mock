variable "environment" {
  description = "Deployment environment label applied to provisioned Docker resources"
  type        = string
  default     = "lab3-local"
}

variable "frontend_port" {
  description = "Host port exposed by the Terraform-provisioned frontend container"
  type        = number
  default     = 8082
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "postgres_user" {
  description = "PostgreSQL database user"
  type        = string
  default     = "taskflow_user"
}

variable "postgres_password" {
  description = "PostgreSQL database password"
  type        = string
  sensitive   = true
  default     = "taskflow_tf_local_pass"
}

variable "jwt_secret" {
  description = "JWT signing secret for the backend service"
  type        = string
  sensitive   = true
  default     = "taskflow_tf_local_jwt_secret"
}
