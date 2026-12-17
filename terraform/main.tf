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

resource "docker_network" "taskflow" {
  name   = "taskflow-terraform-net"
  driver = "bridge"
  labels {
    label = "app"
    value = "taskflow-lab"
  }
}

resource "docker_container" "web" {
  name  = "taskflow-terraform-web"
  image = "nginx:1.27.3-alpine3.20"
  networks_advanced {
    name = docker_network.taskflow.name
  }
  ports {
    internal = 80
    external = 18082
  }
  labels {
    label = "app"
    value = "taskflow-lab"
  }
}

output "app_url" {
  value       = "http://127.0.0.1:18082"
  description = "Local endpoint for the Terraform managed web container."
}
