# Lab 3 — Terraform toolchain requirements.
# Uses the local Docker daemon via the kreuzwerker/docker provider.

terraform {
  required_version = ">= 1.9.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}
