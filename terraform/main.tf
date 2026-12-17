terraform {
  required_version = ">= 1.9"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.6"
    }
  }
}

provider "docker" {
  host = "npipe:////./pipe/docker_engine"
}

# Generate once per local deployment. State contains the values; keep it private.
resource "terraform_data" "credentials" {
  input = sensitive({ db = uuid(), jwt = uuid() })
  lifecycle {
    ignore_changes = [input]
  }
}

resource "docker_network" "app" {
  name   = "ssed-lab3"
  driver = "bridge"
}

resource "docker_volume" "db" {
  name = "ssed-lab3-db"
}

resource "docker_container" "postgres" {
  name  = "ssed-lab3-postgres"
  image = "postgres:16-alpine"
  env = sensitive([
    "POSTGRES_DB=taskflow", "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=${terraform_data.credentials.output.db}"
  ])
  networks_advanced {
    name    = docker_network.app.name
    aliases = ["postgres"]
  }
  volumes {
    volume_name    = docker_volume.db.name
    container_path = "/var/lib/postgresql/data"
  }
  upload {
    content = file("${path.module}/../backend/db/init.sql")
    file    = "/docker-entrypoint-initdb.d/init.sql"
  }
  healthcheck {
    test     = ["CMD", "pg_isready", "-h", "127.0.0.1", "-U", "taskflow_user", "-d", "taskflow"]
    interval = "3s"
    retries  = 20
  }
  wait = true
}

resource "docker_container" "redis" {
  name  = "ssed-lab3-redis"
  image = "redis:7-alpine"
  networks_advanced {
    name    = docker_network.app.name
    aliases = ["redis"]
  }
}

resource "docker_container" "backend" {
  name       = "ssed-lab3-backend"
  image      = "localhost:5000/ssed-backend:1.0.0"
  depends_on = [docker_container.postgres, docker_container.redis]
  env = sensitive([
    "DATABASE_URL=postgresql://taskflow_user:${terraform_data.credentials.output.db}@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379", "PORT=3000",
    "JWT_SECRET=${terraform_data.credentials.output.jwt}"
  ])
  networks_advanced {
    name    = docker_network.app.name
    aliases = ["backend"]
  }
}

resource "docker_container" "frontend" {
  restart    = "unless-stopped"
  name       = "ssed-lab3-frontend"
  image      = "localhost:5000/ssed-frontend:1.0.0"
  depends_on = [docker_container.backend]
  networks_advanced {
    name = docker_network.app.name
  }
  labels {
    label = "lab"
    value = "taskflow-3"
  }
  ports {
    ip       = "127.0.0.1"
    external = 18080
    internal = 80
  }
}

output "app_url" {
  value = "http://127.0.0.1:${docker_container.frontend.ports[0].external}"
}
