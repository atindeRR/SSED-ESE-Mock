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
  name   = "${var.project_name}-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_image" "frontend" {
  name         = var.frontend_image
  keep_locally = true
}

resource "docker_image" "backend" {
  name         = var.backend_image
  keep_locally = true
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

resource "docker_container" "postgres" {
  name    = "${var.project_name}-tf-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=${var.db_password}"
  ]

  mounts {
    target    = "/docker-entrypoint-initdb.d/init.sql"
    source    = abspath("${path.module}/../backend/db/init.sql")
    type      = "bind"
    read_only = true
  }

  networks_advanced {
    name    = docker_network.taskflow_tf_net.name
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
    name    = docker_network.taskflow_tf_net.name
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

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:${var.db_password}@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}"
  ]

  networks_advanced {
    name    = docker_network.taskflow_tf_net.name
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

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

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.taskflow_tf_net.name
    aliases = ["frontend"]
  }

  depends_on = [
    docker_container.backend
  ]

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "frontend"
  }

  labels {
    label = "release_stage"
    value = var.release_stage
  }
}
