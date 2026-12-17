resource "docker_network" "taskflow_net" {
  name   = "ssed-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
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

resource "docker_container" "postgres" {
  name    = "ssed-tf-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.postgres_db}",
    "POSTGRES_USER=${var.postgres_user}",
    "POSTGRES_PASSWORD=${var.postgres_password}",
  ]

  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "redis" {
  name    = "ssed-tf-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["redis"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "backend" {
  name    = "ssed-tf-backend"
  image   = "localhost:5000/ssed-backend:1.0.0"
  restart = "unless-stopped"

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.postgres_user}:${var.postgres_password}@postgres:5432/${var.postgres_db}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["backend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "frontend" {
  name    = "ssed-tf-frontend"
  image   = "localhost:5000/ssed-frontend:1.0.0"
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  depends_on = [
    docker_container.backend,
  ]

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}
