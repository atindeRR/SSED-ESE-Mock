terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = "unix:///var/run/docker.sock"
}

resource "docker_network" "taskflow_network" {
  name = "taskflow-terraform-net"

  labels {
    label = "managed-by"
    value = "terraform"
  }
}

resource "docker_volume" "postgres_data" {
  name = "taskflow-terraform-postgres-data"

  labels {
    label = "managed-by"
    value = "terraform"
  }
}

resource "docker_container" "postgres" {
  name  = "tf-taskflow-postgres"
  image = "postgres:16-alpine"

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=TaskFlow_DB_2026_Secure"
  ]

  networks_advanced {
    name    = docker_network.taskflow_network.name
    aliases = ["postgres"]
  }

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }

  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }

  restart = "unless-stopped"
}

resource "docker_container" "redis" {
  name  = "tf-taskflow-redis"
  image = "redis:7-alpine"

  networks_advanced {
    name    = docker_network.taskflow_network.name
    aliases = ["redis"]
  }

  restart = "unless-stopped"
}

resource "docker_container" "backend" {
  name  = "tf-taskflow-backend"
  image = "ssed-ese-mock-backend:latest"

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:TaskFlow_DB_2026_Secure@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=TaskFlow_Terraform_2026_Secure_Secret"
  ]

  networks_advanced {
    name    = docker_network.taskflow_network.name
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

  restart = "unless-stopped"
}

resource "docker_container" "frontend" {
  name  = "tf-taskflow-frontend"
  image = "ssed-ese-mock-frontend:latest"

  ports {
    internal = 80
    external = 8088
  }

  networks_advanced {
    name = docker_network.taskflow_network.name
  }

  depends_on = [
    docker_container.backend
  ]

  restart = "unless-stopped"
}

output "app_url" {
  value       = "http://localhost:8088"
  description = "Taskflow application endpoint"
}
resource "docker_network" "label_demo" {
  name = "terraform-label-demo"

  labels {
    label = "purpose"
    value = "updated"
  }
}
