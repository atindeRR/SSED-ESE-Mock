terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

variable "env_label" {
  type    = string
  default = "dev"
}

resource "docker_network" "app_net" {
  name   = "tf-app-net"
  driver = "bridge"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

resource "docker_image" "backend" {
  name         = "localhost:5000/ssed-backend:1.0.0"
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = "localhost:5000/ssed-frontend:1.0.0"
  keep_locally = true
}

resource "docker_container" "postgres" {
  name    = "tf-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"
  env = [
    "POSTGRES_USER=taskflow",
    "POSTGRES_PASSWORD=taskflow_pass",
    "POSTGRES_DB=taskflow",
  ]
  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }
  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["postgres"]
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "env"
    value = var.env_label
  }
}

resource "docker_container" "redis" {
  name    = "tf-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"
  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["redis"]
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "env"
    value = var.env_label
  }
}

resource "docker_container" "backend" {
  name    = "tf-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"
  env = [
    "PORT=3000",
    "DATABASE_URL=postgres://taskflow:taskflow_pass@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=change_me_secret",
  ]
  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["backend"]
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "env"
    value = var.env_label
  }
  depends_on = [docker_container.postgres, docker_container.redis]
}

resource "docker_container" "frontend" {
  name    = "tf-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"
  ports {
    internal = 80
    external = 8088
  }
  networks_advanced {
    name = docker_network.app_net.name
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "env"
    value = var.env_label
  }
  depends_on = [docker_container.backend]
}

output "app_url" {
  value       = "http://localhost:8088"
  description = "TaskFlow access endpoint"
}
