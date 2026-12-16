
terraform {
  required_version = ">= 1.9"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = "npipe:////./pipe/docker_engine"
}

resource "docker_network" "app_network" {
  name = "${var.app_name}-network"
}

resource "docker_volume" "postgres_data" {
  name = "${var.app_name}-postgres-data"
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
  name  = "${var.app_name}-postgres"
  image = docker_image.postgres.image_id

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=${var.postgres_password}"
  ]

  networks_advanced {
    name    = docker_network.app_network.name
    aliases = ["postgres"]
  }

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }

  upload {
    file    = "/docker-entrypoint-initdb.d/init.sql"
    content = file("${path.module}/../backend/db/init.sql")
  }

  healthcheck {
    test         = ["CMD-SHELL", "pg_isready -U taskflow_user -d taskflow"]
    interval     = "5s"
    timeout      = "5s"
    retries      = 10
    start_period = "10s"
  }

  wait         = true
  wait_timeout = 60
  restart      = "unless-stopped"

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "redis" {
  name  = "${var.app_name}-redis"
  image = docker_image.redis.image_id

  networks_advanced {
    name    = docker_network.app_network.name
    aliases = ["redis"]
  }

  healthcheck {
    test     = ["CMD", "redis-cli", "ping"]
    interval = "5s"
    timeout  = "5s"
    retries  = 10
  }

  wait         = true
  wait_timeout = 60
  restart      = "unless-stopped"

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "backend" {
  name  = "${var.app_name}-backend"
  image = docker_image.backend.image_id

  env = [
    "DATABASE_URL=postgresql://taskflow_user:${var.postgres_password}@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
    "PORT=3000"
  ]

  networks_advanced {
    name    = docker_network.app_network.name
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

  restart = "unless-stopped"

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "frontend" {
  name  = "${var.app_name}-frontend"
  image = docker_image.frontend.image_id

  ports {
    internal = 80
    external = var.frontend_port
    ip       = "127.0.0.1"
  }

  networks_advanced {
    name = docker_network.app_network.name
  }

  depends_on = [docker_container.backend]

  restart = "unless-stopped"

  labels {
    label = "environment"
    value = var.environment
  }
}
