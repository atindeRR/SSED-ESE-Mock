terraform {
  required_version = ">= 1.5.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0.2"
    }
  }
}

provider "docker" {}

resource "docker_network" "tf_net" {
  name   = "taskflow-tf-net"
  driver = "bridge"
}

resource "docker_image" "tf_frontend" {
  name         = "nginx:1.27.5-alpine"
  keep_locally = true
}

resource "docker_container" "tf_frontend" {
  name         = "taskflow-tf-frontend"
  image        = docker_image.tf_frontend.image_id
  network_mode = "bridge"

  networks_advanced {
    name = docker_network.tf_net.name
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
    label = "environment"
    value = "lab3-staging"
  }
}

output "app_url" {
  description = "TaskFlow Terraform-provisioned frontend URL"
  value       = "http://localhost:8088"
}
