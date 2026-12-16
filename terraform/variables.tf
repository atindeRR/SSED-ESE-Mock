
variable "app_name" {
  type    = string
  default = "ssed-tf"
}

variable "frontend_port" {
  type    = number
  default = 8085
}

variable "environment" {
  type    = string
  default = "production"
}

variable "postgres_password" {
  type      = string
  sensitive = true
}

variable "jwt_secret" {
  type      = string
  sensitive = true
}
