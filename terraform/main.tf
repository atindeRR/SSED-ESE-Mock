terraform {
  required_version = ">= 1.9.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "tf_net" {
  name   = "ssed-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }
}

resource "docker_container" "tf_redis" {
  name    = "ssed-tf-redis"
  image   = "redis:7-alpine"
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["redis"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "cache"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }
}

resource "docker_container" "tf_postgres" {
  name    = "ssed-tf-postgres"
  image   = "postgres:16-alpine"
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=taskflow_secure_pass_2026"
  ]

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "database"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }
}

resource "docker_container" "tf_backend" {
  name    = "ssed-tf-backend"
  image   = "localhost:5000/ssed-backend:1.0.0"
  restart = "unless-stopped"

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:taskflow_secure_pass_2026@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=taskflow_jwt_secret_key_for_local_devops_lab_2026"
  ]

  depends_on = [
    docker_container.tf_postgres,
    docker_container.tf_redis
  ]

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["backend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "backend"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }
}

resource "docker_container" "tf_frontend" {
  name    = "ssed-tf-frontend"
  image   = "localhost:5000/ssed-frontend:1.0.0"
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  depends_on = [
    docker_container.tf_backend
  ]

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "frontend"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }
}
