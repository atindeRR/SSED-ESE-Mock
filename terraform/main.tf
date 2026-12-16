resource "docker_network" "app_net" {
  name   = "ssed-taskflow-tf-net"
  driver = "bridge"
  labels {
    label = "project"
    value = var.project_labels["project"]
  }
  labels {
    label = "environment"
    value = var.project_labels["environment"]
  }
  labels {
    label = "managed_by"
    value = var.project_labels["managed_by"]
  }
}

resource "docker_image" "frontend" {
  name         = var.frontend_image
  keep_locally = true
}

resource "docker_image" "backend" {
  name         = var.backend_image
  keep_locally = true
}

resource "docker_container" "postgres" {
  name  = "ssed-tf-postgres"
  image = "postgres:16-alpine"

  env = [
    "POSTGRES_DB=${var.postgres_db}",
    "POSTGRES_USER=${var.postgres_user}",
    "POSTGRES_PASSWORD=${var.postgres_password}",
  ]

  labels {
    label = "project"
    value = var.project_labels["project"]
  }
  labels {
    label = "environment"
    value = var.project_labels["environment"]
  }
  labels {
    label = "managed_by"
    value = var.project_labels["managed_by"]
  }

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["postgres"]
  }

  restart = "unless-stopped"
}

resource "docker_container" "redis" {
  name  = "ssed-tf-redis"
  image = "redis:7-alpine"

  labels {
    label = "project"
    value = var.project_labels["project"]
  }
  labels {
    label = "environment"
    value = var.project_labels["environment"]
  }
  labels {
    label = "managed_by"
    value = var.project_labels["managed_by"]
  }

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["redis"]
  }

  restart = "unless-stopped"
}

resource "docker_container" "backend" {
  name  = "ssed-tf-backend"
  image = docker_image.backend.image_id

  env = [
    "DATABASE_URL=postgresql://${var.postgres_user}:${var.postgres_password}@postgres:5432/${var.postgres_db}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
    "PORT=3000",
  ]

  labels {
    label = "project"
    value = var.project_labels["project"]
  }
  labels {
    label = "environment"
    value = var.project_labels["environment"]
  }
  labels {
    label = "managed_by"
    value = var.project_labels["managed_by"]
  }

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["backend"]
  }

  restart = "unless-stopped"
  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]
}

resource "docker_container" "frontend" {
  name  = "ssed-tf-frontend"
  image = docker_image.frontend.image_id

  labels {
    label = "project"
    value = var.project_labels["project"]
  }
  labels {
    label = "course"
    value = var.project_labels["course"]
  }
  labels {
    label = "environment"
    value = var.project_labels["environment"]
  }
  labels {
    label = "managed_by"
    value = var.project_labels["managed_by"]
  }

  ports {
    internal = 80
    external = var.host_port
  }

  networks_advanced {
    name    = docker_network.app_net.name
    aliases = ["frontend"]
  }

  restart = "unless-stopped"
  depends_on = [
    docker_container.backend,
  ]
}
