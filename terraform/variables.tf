variable "docker_host" {
  description = "Docker Engine socket"
  type        = string
  default     = "unix:///Users/apple/.docker/run/docker.sock"
}

variable "frontend_port" {
  description = "Published frontend port"
  type        = number
  default     = 8082
}

variable "environment" {
  description = "Infrastructure environment label"
  type        = string
  default     = "staging"
}
