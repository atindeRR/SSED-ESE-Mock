variable "app_name" {
  description = "Application name prefix for provisioned resources"
  type        = string
  default     = "taskflow-tf"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "local"
}

variable "frontend_image" {
  description = "Container image for the frontend web tier"
  type        = string
  default     = "nginx:1.27-alpine"
}

variable "frontend_port" {
  description = "Host port exposed for the frontend endpoint"
  type        = number
  default     = 8088
}
