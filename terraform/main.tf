terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

variable "stage" {
  default = "initial"
}

resource "docker_network" "edge" {
  name = "taskflow-tf-edge"
}

# Reuse the private API and data tier started in Lab 1.
resource "docker_container" "frontend" {
  name  = "taskflow-tf-ui"
  image = "localhost:5000/ssed-frontend:1.0.0"
  networks_advanced {
    name = docker_network.edge.name
  }
  networks_advanced {
    name = "taskflow_app-net"
  }
  labels {
    label = "lab.stage"
    value = var.stage
  }
  ports {
    ip       = "127.0.0.1"
    internal = 80
    external = 18088
  }
}

output "app_url" {
  value = "http://127.0.0.1:${docker_container.frontend.ports[0].external}"
}
