terraform {
  required_version = ">= 1.9.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0.2"
    }
  }
}

provider "docker" {}

resource "docker_network" "taskflow_net" {
  name   = "taskflow-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = var.frontend_image
  keep_locally = true
}

resource "docker_container" "taskflow_redis" {
  name         = "taskflow-tf-redis"
  image        = docker_image.redis.image_id
  restart      = "unless-stopped"
  network_mode = "bridge"

  networks_advanced {
    name = docker_network.taskflow_net.name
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
    value = var.environment
  }
}

resource "docker_container" "taskflow_frontend" {
  name         = "taskflow-tf-frontend"
  image        = docker_image.frontend.image_id
  restart      = "unless-stopped"
  network_mode = "bridge"

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name = docker_network.taskflow_net.name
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
    value = var.environment
  }
}
