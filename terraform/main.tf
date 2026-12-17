terraform {
  required_version = ">= 1.5.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "tf_net" {
  name   = "ssed-tf-net"
  driver = "bridge"
}

resource "docker_volume" "tf_pgdata" {
  name = "ssed-tf-pgdata"
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_container" "tf_web" {
  name  = "ssed-tf-web"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.tf_net.name
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "env"
    value = "lab3"
  }
}

output "network_name" {
  value = docker_network.tf_net.name
}

output "volume_name" {
  value = docker_volume.tf_pgdata.name
}

output "container_name" {
  value = docker_container.tf_web.name
}

output "app_endpoint_url" {
  value = "http://localhost:8088"
}