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

resource "docker_network" "taskflow_net" {
  name   = var.network_name
  driver = "bridge"

  labels {
    label = "project"
    value = var.project_tag
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_image" "frontend" {
  name         = var.frontend_image
  keep_locally = true
}

resource "docker_container" "taskflow_frontend" {
  name    = "${var.project_tag}-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  labels {
    label = "project"
    value = var.project_tag
  }

  labels {
    label = "environment"
    value = var.environment
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}
