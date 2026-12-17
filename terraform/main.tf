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

resource "docker_network" "taskflow_tf_net" {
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

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_container" "tf_redis" {
  name    = "${var.name_prefix}-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name = docker_network.taskflow_tf_net.name
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "cache"
  }
}

resource "docker_container" "tf_web" {
  name    = "${var.name_prefix}-web"
  image   = docker_image.nginx.image_id
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.host_port
  }

  networks_advanced {
    name = docker_network.taskflow_tf_net.name
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
  }

  depends_on = [docker_container.tf_redis]
}
