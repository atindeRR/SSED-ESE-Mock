provider "docker" {}

resource "docker_network" "app_net" {
  name   = "${var.app_name}-net"
  driver = "bridge"

  labels {
    label = "project"
    value = var.app_name
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_image" "frontend" {
  name         = var.frontend_image
  keep_locally = true
}

resource "docker_container" "frontend" {
  name    = "${var.app_name}-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name = docker_network.app_net.name
  }

  labels {
    label = "project"
    value = var.app_name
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
