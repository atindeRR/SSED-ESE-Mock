locals {
  app_env = [
    for line in split("\n", file("${path.module}/../.env")) :
    trimspace(line)
    if trimspace(line) != "" && !startswith(trimspace(line), "#")
  ]
}

resource "docker_network" "app" {
  name   = "ssed-tf-net"
  driver = "bridge"
}

resource "docker_volume" "postgres_data" {
  name = "ssed-tf-postgres-data"
}

resource "docker_container" "postgres" {
  name  = "ssed-tf-postgres"
  image = "postgres:16-alpine"

  env     = local.app_env
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.app.name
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

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "redis" {
  name    = "ssed-tf-redis"
  image   = "redis:7-alpine"
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.app.name
    aliases = ["redis"]
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "backend" {
  name    = "ssed-tf-backend"
  image   = "localhost:5000/ssed-backend:1.0.0"
  env     = local.app_env
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.app.name
    aliases = ["backend"]
  }

  labels {
    label = "environment"
    value = var.environment
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]
}

resource "docker_container" "frontend" {
  name    = "ssed-tf-frontend"
  image   = "localhost:5000/ssed-frontend:1.0.0"
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
    ip       = "127.0.0.1"
  }

  networks_advanced {
    name    = docker_network.app.name
    aliases = ["frontend"]
  }

  labels {
    label = "environment"
    value = var.environment
  }

  depends_on = [docker_container.backend]
}
