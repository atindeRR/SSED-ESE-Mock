resource "docker_network" "app_net" {
  name   = var.network_name
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "app" {
  name    = var.container_name
  image   = var.app_image
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.host_port
  }

  networks_advanced {
    name = docker_network.app_net.name
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = "lab3"
  }
}
