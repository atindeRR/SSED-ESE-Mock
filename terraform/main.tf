terraform {
  required_version = ">= 1.9"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

locals {
  images = {
    frontend = "localhost:5000/ssed-frontend:1.0.0"
    backend  = "localhost:5000/ssed-backend:1.0.0"
    postgres = "postgres:16-alpine"
    redis    = "redis:7-alpine"
  }
}

resource "docker_image" "taskflow" {
  for_each     = local.images
  name         = each.value
  keep_locally = true
}

resource "docker_network" "taskflow" {
  name   = "ssed-terraform"
  driver = "bridge"
}

resource "docker_volume" "postgres" {
  name = "ssed-terraform-postgres"
}

resource "docker_container" "postgres" {
  name  = "ssed-tf-postgres"
  image = docker_image.taskflow["postgres"].image_id
  env   = ["POSTGRES_DB=taskflow", "POSTGRES_USER=taskflow_user", "POSTGRES_PASSWORD=${var.postgres_password}"]

  upload {
    file    = "/docker-entrypoint-initdb.d/init.sql"
    content = file("${path.module}/../backend/db/init.sql")
  }

  volumes {
    volume_name    = docker_volume.postgres.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["postgres"]
  }

  healthcheck {
    test         = ["CMD", "pg_isready", "-h", "127.0.0.1", "-U", "taskflow_user", "-d", "taskflow"]
    interval     = "3s"
    timeout      = "3s"
    retries      = 20
    start_period = "5s"
  }

  wait         = true
  wait_timeout = 75
}

resource "docker_container" "redis" {
  name  = "ssed-tf-redis"
  image = docker_image.taskflow["redis"].image_id

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["redis"]
  }

  healthcheck {
    test     = ["CMD", "redis-cli", "ping"]
    interval = "3s"
    timeout  = "3s"
    retries  = 20
  }

  wait         = true
  wait_timeout = 75
}

resource "docker_container" "backend" {
  name  = "ssed-tf-backend"
  image = docker_image.taskflow["backend"].image_id
  env = [
    "DATABASE_URL=postgresql://taskflow_user:${urlencode(var.postgres_password)}@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["backend"]
  }

  healthcheck {
    test     = ["CMD", "node", "-e", "fetch('http://127.0.0.1:3000/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"]
    interval = "3s"
    timeout  = "3s"
    retries  = 20
  }

  wait         = true
  wait_timeout = 75
  depends_on   = [docker_container.postgres, docker_container.redis]
}

resource "docker_container" "frontend" {
  name    = "ssed-tf-frontend"
  image   = docker_image.taskflow["frontend"].image_id
  restart = "unless-stopped"

  networks_advanced {
    name = docker_network.taskflow.name
  }

  ports {
    internal = 80
    external = var.frontend_port
    ip       = "127.0.0.1"
  }

  labels {
    label = "org.taskflow.environment"
    value = var.environment_label
  }

  depends_on = [docker_container.backend]
}

output "app_url" {
  value = "http://127.0.0.1:${var.frontend_port}"
}
