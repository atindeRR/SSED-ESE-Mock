variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "dev"
}

variable "frontend_port" {
  description = "Host port exposed for the TaskFlow frontend container"
  type        = number
  default     = 8088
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
