terraform {
  required_version = ">= 1.9"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.6"
    }
  }
}
provider "docker" {}

variable "revision" {
  default = "initial"
}

resource "docker_network" "app" {
  name = "ssed-tf-net"
}

locals {
  settings = sensitive({ for line in split("\n", trimspace(file("${path.module}/../.env"))) :
    split("=", line)[0] => trimspace(line) if can(regex("^[A-Z_]+=", line))
  })
}

resource "docker_container" "dependency" {
  for_each = { postgres = "postgres:16-alpine", redis = "redis:7-alpine" }
  name     = "ssed-tf-${each.key}"
  image    = each.value
  env      = each.key == "postgres" ? [for k, v in local.settings : v if startswith(k, "POSTGRES_")] : []
  networks_advanced {
    name    = docker_network.app.name
    aliases = [each.key]
  }
  dynamic "upload" {
    for_each = each.key == "postgres" ? [1] : []
    content {
      file    = "/docker-entrypoint-initdb.d/init.sql"
      content = file("${path.module}/../backend/db/init.sql")
    }
  }
}

resource "docker_container" "backend" {
  name  = "ssed-tf-backend"
  image = "localhost:5000/ssed-backend:1.0.0"
  networks_advanced {
    name    = docker_network.app.name
    aliases = ["backend"]
  }
  env        = [for k in ["DATABASE_URL", "REDIS_URL", "JWT_SECRET", "PORT"] : local.settings[k]]
  depends_on = [docker_container.dependency]
}

resource "docker_container" "frontend" {
  name  = "ssed-tf-frontend"
  image = "localhost:5000/ssed-frontend:1.0.0"
  labels {
    label = "revision"
    value = var.revision
  }
  networks_advanced {
    name = docker_network.app.name
  }
  ports {
    internal = 80
    external = 8082
    ip       = "127.0.0.1"
  }
  depends_on = [docker_container.backend]
}

output "app_url" {
  value = "http://127.0.0.1:${docker_container.frontend.ports[0].external}"
}
