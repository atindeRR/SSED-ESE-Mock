resource "docker_network" "taskflow" {
  name = "ssed-terraform-net"

  labels {
    label = "project"
    value = "taskflow"
  }
}

variable "postgres_password" {
  description = "Local Terraform lab password for PostgreSQL"
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "Local Terraform lab signing secret"
  type        = string
  sensitive   = true
}

resource "docker_volume" "postgres_data" {
  name = "ssed-terraform-postgres-data"

  labels {
    label = "project"
    value = "taskflow"
  }
}

resource "docker_image" "backend" {
  name = "ssed-backend:terraform"
  build {
    context = "${path.module}/../backend"
  }
  keep_locally = true
}

resource "docker_image" "frontend" {
  name = "ssed-frontend:terraform"
  build {
    context = "${path.module}/../frontend"
  }
  keep_locally = true
}

resource "docker_container" "postgres" {
  name  = "ssed-terraform-postgres"
  image = "postgres:16-alpine"
  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=${var.postgres_password}"
  ]

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }
  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/10-init.sql"
    read_only      = true
  }

  networks_advanced {
    name = docker_network.taskflow.name
  }

  labels {
    label = "project"
    value = "taskflow"
  }
}

resource "docker_container" "redis" {
  name  = "ssed-terraform-redis"
  image = "redis:7-alpine"

  networks_advanced {
    name = docker_network.taskflow.name
  }

  labels {
    label = "project"
    value = "taskflow"
  }
}

resource "docker_container" "backend" {
  name  = "ssed-terraform-backend"
  image = docker_image.backend.image_id
  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:${var.postgres_password}@ssed-terraform-postgres:5432/taskflow",
    "REDIS_URL=redis://ssed-terraform-redis:6379",
    "JWT_SECRET=${var.jwt_secret}"
  ]
  depends_on = [docker_container.postgres, docker_container.redis]

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["backend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }
}

resource "docker_container" "frontend" {
  name       = "ssed-terraform-frontend"
  image      = docker_image.frontend.image_id
  depends_on = [docker_container.backend]

  ports {
    internal = 80
    external = 8088
  }

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }
}

output "app_url" {
  description = "Local endpoint for the Terraform-managed TaskFlow frontend"
  value       = "http://localhost:8088"
}
