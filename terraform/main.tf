terraform {
  required_version = ">= 1.9.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "app_net" {
  name   = var.network_name
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }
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
  name         = var.backend_image
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = var.frontend_image
  keep_locally = true
}

resource "docker_container" "postgres" {
  name    = "tf-taskflow-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.postgres_db}",
    "POSTGRES_USER=${var.postgres_user}",
    "POSTGRES_PASSWORD=${var.postgres_password}",
  ]

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "database"
  }
}

resource "docker_container" "redis" {
  name    = "tf-taskflow-redis"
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
    label = "tier"
    value = "cache"
  }
}

resource "docker_container" "backend" {
  name    = "tf-taskflow-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.postgres_user}:${var.postgres_password}@postgres:5432/${var.postgres_db}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "backend"
  }
}

resource "docker_container" "frontend" {
  name    = "tf-taskflow-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name = docker_network.app_net.name
  }

  depends_on = [
    docker_container.backend,
  ]

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "frontend"
  }

  labels {
    label = "env"
    value = "lab3"
  }
}
