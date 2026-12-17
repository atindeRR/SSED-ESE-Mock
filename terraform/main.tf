terraform {
  required_version = ">= 1.9.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

variable "env_label" {
  description = "Environment label for TaskFlow Terraform resources"
  type        = string
  default     = "lab3-iac"
}

resource "docker_network" "taskflow_net" {
  name   = "taskflow-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.env_label
  }
}

resource "docker_image" "taskflow_frontend" {
  name         = "localhost:5000/ssed-frontend:1.0.0"
  keep_locally = true
}

resource "docker_container" "taskflow_web" {
  name  = "taskflow-tf-web"
  image = docker_image.taskflow_frontend.image_id

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  ports {
    internal = 80
    external = 8088
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "managed-by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = var.env_label
  }
}

output "app_url" {
  description = "TaskFlow Terraform-managed frontend URL"
  value       = "http://127.0.0.1:8088"
}

output "network_name" {
  description = "Terraform-managed Docker bridge network"
  value       = docker_network.taskflow_net.name
}
