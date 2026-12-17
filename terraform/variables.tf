variable "project_name" {
  description = "Prefix for Terraform-managed Docker resources"
  type        = string
  default     = "tf-taskflow"
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "staging"
}

variable "frontend_image" {
  description = "Pinned container image for the web tier"
  type        = string
  default     = "nginx:1.27-alpine"
}

variable "frontend_port" {
  description = "Host port exposed for the Terraform-provisioned web container"
  type        = number
  default     = 8088
}
