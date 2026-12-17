# Lab 3 — TaskFlow infrastructure provisioned declaratively.
#
# Replaces the manual `docker run`/`docker compose` setup from Lab 1 with
# Terraform code: an isolated user-defined bridge network, a PostgreSQL
# database with a persistent volume, a Redis cache, the TaskFlow backend
# API, and the Nginx-served frontend — built from the versioned images
# published to the local registry in Lab 2.
#
# Only the frontend's web port is published (8090 on the host); the
# database, cache, and API stay internal to the bridge network, exactly
# like the Lab 1 topology. The demo credentials below configure an
# isolated, disposable local database created by this stack.

provider "docker" {
  host = "npipe:////./pipe/docker_engine"
}

locals {
  project     = "ssed-ese-mock"
  environment = "lab3"

  common_labels = {
    project     = local.project
    environment = local.environment
    managed_by  = "terraform"
  }
}

# ------------------------------------------------------------------------------
# Variables (isolated demo-stack credentials — not production secrets)
# ------------------------------------------------------------------------------

variable "db_user" {
  description = "PostgreSQL superuser created by the demo database container"
  type        = string
  default     = "taskflow_user"
}

variable "db_password" {
  description = "Password for the disposable local demo database"
  type        = string
  default     = "lab3_demo_only"
}

variable "db_name" {
  description = "Database name created inside the demo PostgreSQL instance"
  type        = string
  default     = "taskflow"
}

variable "jwt_secret" {
  description = "JWT signing secret for the demo backend"
  type        = string
  default     = "lab3_demo_jwt_secret"
}

# ------------------------------------------------------------------------------
# Network
# ------------------------------------------------------------------------------

resource "docker_network" "taskflow_net" {
  name   = "tf-taskflow-net"
  driver = "bridge"

  labels {
    label = "project"
    value = local.common_labels.project
  }

  labels {
    label = "environment"
    value = local.common_labels.environment
  }

  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
}

# ------------------------------------------------------------------------------
# Data tier: PostgreSQL (persistent volume) + Redis cache
# ------------------------------------------------------------------------------

resource "docker_volume" "taskflow_pgdata" {
  name = "tf-taskflow-pgdata"

  labels {
    label = "project"
    value = local.common_labels.project
  }

  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
}

resource "docker_container" "taskflow_db" {
  name    = "tf-taskflow-db"
  image   = "postgres:16-alpine"
  restart = "unless-stopped"

  env = [
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
    "POSTGRES_DB=${var.db_name}",
  ]

  volumes {
    volume_name    = docker_volume.taskflow_pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  labels {
    label = "project"
    value = local.common_labels.project
  }

  labels {
    label = "role"
    value = "database"
  }

  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
}

resource "docker_container" "taskflow_cache" {
  name    = "tf-taskflow-redis"
  image   = "redis:7-alpine"
  restart = "unless-stopped"

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  labels {
    label = "project"
    value = local.common_labels.project
  }

  labels {
    label = "role"
    value = "cache"
  }

  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
}

# ------------------------------------------------------------------------------
# App tier: backend API + frontend (Nginx reverse proxy)
# ------------------------------------------------------------------------------

resource "docker_container" "taskflow_api" {
  name    = "tf-taskflow-api"
  image   = "localhost:5000/ssed-backend:1.0.0"
  restart = "unless-stopped"

  env = [
    "DATABASE_URL=postgresql://${var.db_user}:${var.db_password}@${docker_container.taskflow_db.name}:5432/${var.db_name}",
    "REDIS_URL=redis://${docker_container.taskflow_cache.name}:6379",
    "JWT_SECRET=${var.jwt_secret}",
    "PORT=3000",
  ]

  networks_advanced {
    name = docker_network.taskflow_net.name

    # The frontend image's Nginx config resolves its upstream by the
    # service name "backend" (same contract as the Lab 1 compose file),
    # so publish the API container on the network under that alias.
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.taskflow_db,
    docker_container.taskflow_cache,
  ]

  labels {
    label = "project"
    value = local.common_labels.project
  }

  labels {
    label = "role"
    value = "api"
  }

  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
}

resource "docker_container" "taskflow_web" {
  name    = "tf-taskflow-web"
  image   = "localhost:5000/ssed-frontend:1.0.0"
  restart = "unless-stopped"

  ports {
    internal = 80
    external = 8090
  }

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  depends_on = [
    docker_container.taskflow_api,
  ]

  labels {
    label = "project"
    value = local.common_labels.project
  }

  labels {
    label = "role"
    value = "web"
  }

  labels {
    label = "app_version"
    value = "1.0.0"
  }

  labels {
    label = "managed_by"
    value = local.common_labels.managed_by
  }
}
