
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
  }
}

provider "docker" {
  host = "npipe:////.//pipe//docker_engine"
}

# Pull the Nginx image
resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

# Create a dedicated bridge network
resource "docker_network" "lab_network" {
  name   = "ssed-lab3-network"
  driver = "bridge"

  labels {
    label = "project"
    value = "SSED-DevOps"
  }
}

# Deploy an Nginx container
resource "docker_container" "web" {
  name  = "ssed-lab3-web"
  image = docker_image.nginx.image_id

  ports {
    internal = 80
    external = 8088
  }

  networks_advanced {
    name = docker_network.lab_network.name
  }

  labels {
    label = "environment"
    value = "lab3"
  }

  restart = "unless-stopped"
}

# Display the application endpoint
output "web_endpoint" {
  description = "URL of the deployed Nginx container"
  value       = "http://localhost:8088"
}

output "container_ip" {
  description = "Private IP address of the Nginx container"
  value       = docker_container.web.network_data[0].ip_address
}
