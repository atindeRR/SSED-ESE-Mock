
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "taskflow" {
  name = "terraform-taskflow-net"

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "postgres" {
  name  = "terraform-taskflow-postgres"
  image = "postgres:16-alpine"

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=TaskFlowLab_DB_2026"
  ]

  networks_advanced {
    name = docker_network.taskflow.name
  }

  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "redis" {
  name  = "terraform-taskflow-redis"
  image = "redis:7-alpine"

  networks_advanced {
    name = docker_network.taskflow.name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "backend" {
  name  = "backend"
  image = "ssed-backend:1.0.0"

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:TaskFlowLab_DB_2026@terraform-taskflow-postgres:5432/taskflow",
    "REDIS_URL=redis://terraform-taskflow-redis:6379",
    "JWT_SECRET=TaskFlowLab_JWT_Secret_2026"
  ]

  networks_advanced {
    name = docker_network.taskflow.name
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

resource "docker_container" "frontend" {
  name    = "terraform-taskflow-frontend"
  image   = "ssed-frontend:1.0.0"
  restart = "unless-stopped"

  networks_advanced {
    name = docker_network.taskflow.name
  }

  ports {
    internal = 80
    external = 18080
  }

  depends_on = [
    docker_container.backend
  ]

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "project"
    value = "taskflow"
  }
}

output "app_url" {
  description = "Terraform-managed TaskFlow frontend endpoint"
  value       = "http://localhost:18080"
}
