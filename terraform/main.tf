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

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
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
  upload {
    file    = "/docker-entrypoint-initdb.d/init.sql"
    content = file("${path.module}/../backend/db/init.sql")
  }
  name    = "tf-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=change_this_db_password"
  ]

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
  name    = "tf-redis"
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
  name    = "tf-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:change_this_db_password@postgres:5432/taskflow",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=replace_with_a_long_random_secret"
  ]

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["backend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "backend"
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]
}

resource "docker_container" "frontend" {
  name    = "tf-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  ports {
    ip       = "127.0.0.1"
    internal = 80
    external = var.frontend_host_port
  }

  networks_advanced {
    name    = docker_network.taskflow_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "frontend"
  }

  labels {
    label = "revision"
    value = "2"
  }

  depends_on = [
    docker_container.backend
  ]
}
