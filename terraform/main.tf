terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

# Create an isolated Docker network
resource "docker_network" "lab3_network" {
  name = "terraform-lab3-network"

  labels {
    label = "managed-by"
    value = "terraform"
  }
}

# Download the Nginx image
resource "docker_image" "nginx" {
  name         = "nginx:alpine"
  keep_locally = true
}

# Create an Nginx container
resource "docker_container" "lab3_web" {
  name  = "terraform-lab3-web"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.lab3_network.name
  }

  ports {
    internal = 80
    external = 8088
    ip       = "127.0.0.1"
  }

  labels {
    label = "managed-by"
    value = "lab3"
  }
}

# Display application endpoint
output "app_url" {
  value = "http://localhost:8088"
}
