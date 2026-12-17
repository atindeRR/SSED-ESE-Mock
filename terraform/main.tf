terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.6"
    }
  }
}
provider "docker" {}
resource "docker_network" "edge" {
  name = "taskflow-preview"
}
data "docker_network" "app" {
  name = "ssed-ese-mock_app-net"
}
resource "docker_container" "preview" {
  image = "localhost:5001/ssed-frontend:1.0.0"
  name  = "taskflow-preview"
  networks_advanced { name = docker_network.edge.name }
  networks_advanced { name = data.docker_network.app.name }
  labels {
    label = "stage"
    value = "reviewed"
  }
  ports {
    internal = 80
    external = 8082
    ip       = "127.0.0.1"
  }
}
output "app_url" {
  value = "http://127.0.0.1:${docker_container.preview.ports[0].external}"
}
