resource "docker_network" "taskflow_net" {
  name   = "${var.project_name}-tf-net"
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
  name  = "postgres"
  image = "postgres:16-alpine"

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=change_this_db_password",
  ]

  volumes {
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    host_path      = replace(abspath("${path.module}/../backend/db/init.sql"), "\\", "/")
    read_only      = true
  }

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  restart = "unless-stopped"

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "redis" {
  name  = "redis"
  image = "redis:7-alpine"

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  restart = "unless-stopped"

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "backend" {
  name  = "backend"
  image = "localhost:5000/ssed-backend:1.0.0"

  env = [
    "DATABASE_URL=postgresql://taskflow_user:change_this_db_password@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=replace_with_a_long_random_secret",
    "PORT=3000",
  ]

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  restart = "unless-stopped"

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "frontend" {
  name  = "frontend"
  image = "localhost:5000/ssed-frontend:1.0.0"

  ports {
    internal = 80
    external = var.app_port
  }

  networks_advanced {
    name = docker_network.taskflow_net.name
  }

  restart = "unless-stopped"

  depends_on = [
    docker_container.backend,
  ]

  labels {
    label = "project"
    value = var.project_name
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}
