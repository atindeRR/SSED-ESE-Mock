resource "docker_network" "app_net" {
  name   = "${var.project_name}-net"
  driver = "bridge"

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }

  labels {
    label = "release_tier"
    value = "web-proxy-v2"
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
    name    = docker_network.app_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }

  labels {
    label = "release_tier"
    value = "web-proxy-v2"
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_name}-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["redis"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }

  labels {
    label = "release_tier"
    value = "web-proxy-v2"
  }
}

resource "docker_container" "backend" {
  name    = "${var.project_name}-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.postgres_user}:${var.postgres_password}@postgres:5432/${var.postgres_db}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["backend"]
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }

  labels {
    label = "release_tier"
    value = "web-proxy-v2"
  }
}

resource "docker_container" "frontend" {
  name    = "${var.project_name}-frontend"
  image   = docker_image.frontend.image_id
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
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = var.environment_label
  }

  labels {
    label = "release_tier"
    value = "web-proxy-v2"
  }
}
