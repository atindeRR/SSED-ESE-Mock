# Lab 3 - TaskFlow infrastructure as code with Terraform (kreuzwerker/docker provider)
# Provisions an isolated bridge network and the four TaskFlow containers on the
# local Docker Engine. Uses host port 8090 so it never conflicts with Lab 1 (port 80).

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = var.docker_host
}

locals {
  common_labels = {
    project    = "taskflow"
    lab        = "lab3"
    managed_by = "terraform"
    owner      = var.owner
  }
}

resource "docker_network" "app_net" {
  name   = "${var.project_name}-net"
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

resource "docker_container" "postgres" {
  name    = "${var.project_name}-postgres"
  image   = var.postgres_image
  restart = "unless-stopped"
  labels {
    label = "project"
    value = local.common_labels.project
  }
  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
  labels {
    label = "owner"
    value = local.common_labels.owner
  }

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  volumes {
    host_path      = replace(abspath("${path.module}/../backend/db/init.sql"), "\\", "/")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
  }

  networks_advanced {
    name = docker_network.app_net.name
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U ${var.db_user} -d ${var.db_name}"]
    interval = "10s"
    timeout  = "5s"
    retries  = 10
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_name}-redis"
  image   = var.redis_image
  restart = "unless-stopped"
  labels {
    label = "project"
    value = local.common_labels.project
  }
  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
  labels {
    label = "owner"
    value = local.common_labels.owner
  }

  networks_advanced {
    name = docker_network.app_net.name
  }

  healthcheck {
    test     = ["CMD", "redis-cli", "ping"]
    interval = "10s"
    timeout  = "5s"
    retries  = 10
  }
}

resource "docker_container" "backend" {
  name    = "${var.project_name}-backend"
  image   = var.backend_image
  restart = "unless-stopped"
  labels {
    label = "project"
    value = local.common_labels.project
  }
  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
  labels {
    label = "owner"
    value = local.common_labels.owner
  }

  env = [
    "DATABASE_URL=postgresql://${var.db_user}:${var.db_password}@${var.project_name}-postgres:5432/${var.db_name}",
    "REDIS_URL=redis://${var.project_name}-redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
    "PORT=3000",
  ]

  networks_advanced {
    name = docker_network.app_net.name
  }

  healthcheck {
    test     = ["CMD-SHELL", "wget -qO- http://127.0.0.1:3000/health >/dev/null 2>&1 || exit 1"]
    interval = "15s"
    timeout  = "5s"
    retries  = 10
  }

  depends_on = [docker_container.postgres, docker_container.redis]
}

resource "docker_container" "frontend" {
  name    = "${var.project_name}-frontend"
  image   = var.frontend_image
  restart = "unless-stopped"
  labels {
    label = "project"
    value = local.common_labels.project
  }
  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
  labels {
    label = "owner"
    value = local.common_labels.owner
  }

  env = [
    "BACKEND_HOST=${var.project_name}-backend",
  ]

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name = docker_network.app_net.name
  }

  depends_on = [docker_container.backend]
}
