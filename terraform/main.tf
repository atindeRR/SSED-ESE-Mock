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
  default = "demo"
}

resource "docker_network" "lab" {
  name = "ssed-tf"
}

data "docker_network" "app" {
  name = "ssed-ese-mock_app-net"
}

resource "docker_container" "frontend" {
  name  = "ssed-tf-ui"
  image = "localhost:5000/ssed-frontend:1.0.0"
  networks_advanced {
    name = docker_network.lab.name
  }
  networks_advanced {
    name = data.docker_network.app.name
  }
  labels {
    label = "stage"
    value = var.stage
  }
  ports {
    internal = 80
    external = 18080
    ip       = "127.0.0.1"
  }
}

output "app_url" {
  value = "http://127.0.0.1:18080"
}
