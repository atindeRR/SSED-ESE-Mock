terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_image" "nginx" {
  name         = "nginx:alpine"
  keep_locally = true
}

resource "docker_network" "lab3" {
  name = "tf-lab3-network"

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "lab"
    value = "lab3"
  }
}

resource "docker_container" "web" {
  name  = "tf-lab3-nginx"
  image = docker_image.nginx.image_id

  ports {
    internal = 80
    external = 8082
  }

  networks_advanced {
    name = docker_network.lab3.name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "lab"
    value = "lab3"
  }
}

output "web_endpoint" {
  description = "Terraform-managed Nginx web endpoint"
  value       = "http://localhost:8082"
}
