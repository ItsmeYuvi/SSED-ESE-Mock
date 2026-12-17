terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.6"
    }
  }
}
provider "docker" {}

resource "docker_network" "lab" {
  name = "ssed-tf"
}

locals {
  env = [for line in split("\n", file("${path.module}/../.env")) : trimspace(line) if can(regex("^[A-Z_]+=", line))]
  images = {
    postgres = "postgres:16-alpine"
    redis    = "redis:7-alpine"
    backend  = "localhost:5000/ssed-backend:1.0.0"
    frontend = "localhost:5000/ssed-frontend:1.0.0"
  }
}

data "docker_image" "app" {
  for_each = local.images
  name     = each.value
}

resource "docker_container" "internal" {
  for_each = toset(["postgres", "redis", "backend"])
  name     = "ssed-tf-${each.key}"
  image    = data.docker_image.app[each.key].id
  env      = each.key == "redis" ? [] : local.env
  restart  = "on-failure"
  networks_advanced {
    name    = docker_network.lab.name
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

resource "docker_container" "web" {
  name       = "ssed-tf-frontend"
  image      = data.docker_image.app["frontend"].id
  depends_on = [docker_container.internal]
  labels {
    label = "stage"
    value = "rehearsal"
  }
  networks_advanced {
    name = docker_network.lab.name
  }
  ports {
    ip       = "127.0.0.1"
    internal = 80
    external = 8082
  }
}
output "app_url" {
  value = "http://127.0.0.1:${docker_container.web.ports[0].external}"
}
