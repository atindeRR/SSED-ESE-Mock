provider "docker" {}

resource "docker_network" "taskflow_tf_net" {
  name   = "taskflow-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "managed_by"
    value = "terraform"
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

resource "docker_image" "backend" {
  name         = var.backend_image
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = var.frontend_image
  keep_locally = true
}

resource "docker_container" "postgres" {
  name    = "taskflow-tf-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}"
  ]

  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }

  networks_advanced {
    name    = docker_network.taskflow_tf_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "app"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "database"
  }

  labels {
    label = "env"
    value = var.environment
  }
}

resource "docker_container" "redis" {
  name    = "taskflow-tf-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.taskflow_tf_net.name
    aliases = ["redis"]
  }

  labels {
    label = "app"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "cache"
  }

  labels {
    label = "env"
    value = var.environment
  }
}

resource "docker_container" "backend" {
  name    = "taskflow-tf-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.db_user}:${var.db_password}@postgres:5432/${var.db_name}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}"
  ]

  networks_advanced {
    name    = docker_network.taskflow_tf_net.name
    aliases = ["backend"]
  }

  labels {
    label = "app"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "backend"
  }

  labels {
    label = "env"
    value = var.environment
  }
}

resource "docker_container" "frontend" {
  name    = "taskflow-tf-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  depends_on = [docker_container.backend]

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.taskflow_tf_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "app"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "frontend"
  }

  labels {
    label = "env"
    value = var.environment
  }
}
