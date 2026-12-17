terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "docker" {
  host = "npipe:////./pipe/dockerDesktopLinuxEngine"
}

# Generate secure application credentials
resource "random_password" "db_password" {
  length  = 24
  special = false
}

resource "random_password" "jwt_secret" {
  length  = 48
  special = false
}

# Docker images already available locally
resource "docker_image" "backend" {
  name         = "ssed-backend:1.0.0"
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = "ssed-frontend:1.0.0"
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

# Dedicated Terraform network
resource "docker_network" "taskflow_network" {
  name   = "tf-taskflow-net"
  driver = "bridge"

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "lab"
    value = "lab3"
  }
}

# Persistent PostgreSQL storage
resource "docker_volume" "postgres_data" {
  name = "tf-taskflow-postgres-data"
}

# PostgreSQL database
resource "docker_container" "postgres" {
  name  = "tf-taskflow-postgres"
  image = docker_image.postgres.image_id

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=${random_password.db_password.result}"
  ]

  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name    = docker_network.taskflow_network.name
    aliases = ["backend"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "lab"
    value = "lab3"
  }
}

# Redis cache
resource "docker_container" "redis" {
  name  = "tf-taskflow-redis"
  image = docker_image.redis.image_id

  networks_advanced {
    name = docker_network.taskflow_network.name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

# Node.js backend API
resource "docker_container" "backend" {
  name  = "tf-taskflow-backend"
  image = docker_image.backend.image_id

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:${random_password.db_password.result}@tf-taskflow-postgres:5432/taskflow",
    "REDIS_URL=redis://tf-taskflow-redis:6379",
    "JWT_SECRET=${random_password.jwt_secret.result}"
  ]

  networks_advanced {
    name    = docker_network.taskflow_network.name
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

# Nginx frontend
resource "docker_container" "frontend" {
  name  = "tf-taskflow-frontend"
  image = docker_image.frontend.image_id

  ports {
    internal = 80
    external = 8082
    ip       = "127.0.0.1"
  }

  networks_advanced {
    name = docker_network.taskflow_network.name
  }

  depends_on = [
    docker_container.backend
  ]

  labels {
    label = "managed_by"
    value = "terraform"
  }
  labels {
    label = "change_demo"
    value = "lab3-v1"
  }
}

# Display application endpoint
output "taskflow_url" {
  description = "Terraform-managed TaskFlow application URL"
  value       = "http://localhost:8082"
}
