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

resource "docker_network" "app_net" {
  name   = "${var.project_name}-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_volume" "postgres_data" {
  name = "${var.project_name}_tf_pgdata"

  labels {
    label = "project"
    value = var.project_name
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
  name    = "${var.project_name}-tf-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }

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
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "database"
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_name}-tf-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["redis"]
  }

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "cache"
  }
}

resource "docker_container" "backend" {
  name    = "${var.project_name}-tf-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.db_user}:${var.db_password}@postgres:5432/${var.db_name}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["backend"]
  }

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "backend"
  }
}

resource "docker_container" "frontend" {
  name    = "${var.project_name}-tf-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  depends_on = [
    docker_container.backend,
  ]

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "frontend"
  }
}
