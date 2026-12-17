variable "frontend_image" {
  description = "Container image for the TaskFlow frontend"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "frontend_port" {
  description = "Host port mapped to the Terraform-managed frontend container"
  type        = number
  default     = 8088
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "lab3-dev"
}
