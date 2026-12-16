variable "project_name" {
  description = "Prefix for Terraform-managed Docker resources"
  type        = string
  default     = "ssed-tf"
}

variable "environment" {
  description = "Environment label attached to provisioned resources"
  type        = string
  default     = "lab3"
}

variable "frontend_port" {
  description = "Host port mapped to the TaskFlow frontend Nginx container"
  type        = number
  default     = 8088
}

variable "frontend_image" {
  description = "Pinned TaskFlow frontend image reference"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Pinned TaskFlow backend image reference"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}
