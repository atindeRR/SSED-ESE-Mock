resource "random_password" "db_password" {
  length  = 24
  special = false
}

resource "random_password" "jwt_secret" {
  length  = 48
  special = false
}

locals {
  effective_db_password = coalesce(var.db_password, random_password.db_password.result)
  effective_jwt_secret  = coalesce(var.jwt_secret, random_password.jwt_secret.result)
}

resource "docker_network" "tf_net" {
  name   = "${var.project_name}-net"
  driver = "bridge"

  labels {
    label = "managed_by"
    value = "terraform"
  }
  labels {
    label = "environment"
    value = var.environment_tag
  }
}

resource "docker_volume" "tf_pgdata" {
  name = "${var.project_name}-pgdata"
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
  name    = "${var.project_name}-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${local.effective_db_password}"
  ]

  mounts {
    target    = "/var/lib/postgresql/data"
    source    = docker_volume.tf_pgdata.name
    type      = "volume"
    read_only = false
  }

  upload {
    content = file("${path.module}/../backend/db/init.sql")
    file    = "/docker-entrypoint-initdb.d/init.sql"
  }

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
  labels {
    label = "tier"
    value = "database"
  }
  labels {
    label = "environment"
    value = var.environment_tag
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_name}-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["redis"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
  labels {
    label = "tier"
    value = "cache"
  }
  labels {
    label = "environment"
    value = var.environment_tag
  }
}

resource "docker_container" "backend" {
  name    = "${var.project_name}-backend"
  image   = var.backend_image
  restart = "unless-stopped"

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.db_user}:${local.effective_db_password}@postgres:5432/${var.db_name}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${local.effective_jwt_secret}"
  ]

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["backend"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
  labels {
    label = "tier"
    value = "backend"
  }
  labels {
    label = "environment"
    value = var.environment_tag
  }
}

resource "docker_container" "frontend" {
  name    = "${var.project_name}-frontend"
  image   = var.frontend_image
  restart = "unless-stopped"

  depends_on = [
    docker_container.backend
  ]

  ports {
    internal = 80
    external = var.frontend_port
    ip       = "127.0.0.1"
  }

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
  labels {
    label = "tier"
    value = "frontend"
  }
  labels {
    label = "environment"
    value = var.environment_tag
  }
}
