terraform {
  required_version = ">= 1.5.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "taskflow_net" {
  name   = "taskflow-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_container" "taskflow_web" {
  name  = "taskflow-tf-web"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  ports {
    internal = 80
    external = 8088
  }

  labels {
    label = "app"
    value = "taskflow"
  }

  labels {
    label = "env"
    value = "lab3"
  }
}

output "app_url" {
  description = "Access endpoint for the Terraform-provisioned container"
  value       = "http://localhost:8088"
}