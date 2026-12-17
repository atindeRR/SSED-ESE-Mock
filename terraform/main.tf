resource "random_password" "db_password" {
  length  = 20
  special = false
}

resource "random_password" "jwt_secret" {
  length  = 32
  special = false
}

resource "docker_network" "taskflow_net" {
  name   = var.network_name
  driver = "bridge"

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "environment"
    value = var.environment
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_image" "postgres" {
  name         = var.postgres_image
  keep_locally = true
}

resource "docker_image" "redis" {
  name         = var.redis_image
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
  name    = "${var.project_name}-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${random_password.db_password.result}"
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
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "database"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_name}-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["redis"]
  }

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "cache"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "backend" {
  name    = "${var.project_name}-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.db_user}:${random_password.db_password.result}@postgres:5432/${var.db_name}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${random_password.jwt_secret.result}"
  ]

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["backend"]
  }

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "backend"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}

resource "docker_container" "frontend" {
  name    = "${var.project_name}-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  depends_on = [
    docker_container.backend
  ]

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "tier"
    value = "frontend"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}
