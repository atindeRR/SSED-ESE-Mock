provider "docker" {}

resource "docker_network" "tf_net" {
  name   = "${var.project_prefix}-net"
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

resource "docker_volume" "tf_pgdata" {
  name = "${var.project_prefix}-pgdata"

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

resource "docker_container" "postgres" {
  name    = "${var.project_prefix}-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.postgres_db}",
    "POSTGRES_USER=${var.postgres_user}",
    "POSTGRES_PASSWORD=${var.postgres_password}",
  ]

  volumes {
    volume_name    = docker_volume.tf_pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  mounts {
    target    = "/docker-entrypoint-initdb.d/init.sql"
    source    = abspath("${path.module}/../backend/db/init.sql")
    type      = "bind"
    read_only = true
  }

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "env"
    value = var.env_label
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_prefix}-redis"
  image   = docker_image.redis.image_id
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
    label = "env"
    value = var.env_label
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "backend" {
  name       = "${var.project_prefix}-backend"
  image      = "localhost:5000/ssed-backend:1.0.0"
  restart    = "unless-stopped"
  depends_on = [docker_container.postgres, docker_container.redis]

  env = [
    "PORT=4000",
    "DATABASE_URL=postgresql://${var.postgres_user}:${var.postgres_password}@postgres:5432/${var.postgres_db}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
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
    label = "env"
    value = var.env_label
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "frontend" {
  name       = "${var.project_prefix}-frontend"
  image      = "localhost:5000/ssed-frontend:1.0.0"
  restart    = "unless-stopped"
  depends_on = [docker_container.backend]

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.tf_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "env"
    value = var.env_label
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}
