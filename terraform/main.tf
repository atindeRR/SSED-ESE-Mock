resource "docker_network" "app_net" {
  name   = "${var.project_name}-net"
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

resource "docker_container" "postgres" {
  name    = "${var.project_name}-postgres"
  image   = "postgres:16-alpine"
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "environment"
    value = var.environment
  }

  labels {
    label = "tier"
    value = "database"
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_name}-redis"
  image   = "redis:7-alpine"
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["redis"]
  }

  labels {
    label = "environment"
    value = var.environment
  }

  labels {
    label = "tier"
    value = "cache"
  }
}

resource "docker_container" "backend" {
  name    = "${var.project_name}-backend"
  image   = var.backend_image
  restart = "unless-stopped"

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.db_user}:${var.db_password}@postgres:5432/${var.db_name}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["backend"]
  }

  labels {
    label = "environment"
    value = var.environment
  }

  labels {
    label = "tier"
    value = "backend"
  }
}

resource "docker_container" "frontend" {
  name    = "${var.project_name}-frontend"
  image   = var.frontend_image
  restart = "unless-stopped"

  depends_on = [
    docker_container.backend,
  ]

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "environment"
    value = var.environment
  }

  labels {
    label = "tier"
    value = "frontend"
  }
}
