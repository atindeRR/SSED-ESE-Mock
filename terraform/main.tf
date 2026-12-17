resource "docker_network" "taskflow_net" {
  name   = "taskflow-tf-net"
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

resource "docker_volume" "pgdata" {
  name = "taskflow-tf-pgdata"

  labels {
    label = "project"
    value = "taskflow"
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
  name    = "tf-taskflow-postgres"
  image   = docker_image.postgres.image_id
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

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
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
    label = "tier"
    value = "database"
  }
}

resource "docker_container" "redis" {
  name    = "tf-taskflow-redis"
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
    label = "tier"
    value = "cache"
  }
}

resource "docker_container" "backend" {
  name    = "tf-taskflow-backend"
  image   = var.backend_image
  restart = "unless-stopped"

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.db_user}:${var.db_password}@postgres:5432/${var.db_name}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "backend"
  }
}

resource "docker_container" "frontend" {
  name    = "tf-taskflow-frontend"
  image   = var.frontend_image
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["frontend"]
  }

  depends_on = [
    docker_container.backend,
  ]

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}
