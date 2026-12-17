variable "docker_host" {
  description = "Docker Engine endpoint used by the Terraform Docker provider"
  type        = string
  default     = "npipe:////./pipe/dockerDesktopLinuxEngine"
}

variable "project_name" {
  description = "Name prefix and project label for provisioned resources"
  type        = string
  default     = "taskflow"
}

variable "app_port" {
  description = "Host port that exposes the TaskFlow web frontend"
  type        = number
  default     = 3002
}
