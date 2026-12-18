resource "random_password" "postgres_password" {
  length  = 24
  special = false
}

resource "random_password" "jwt_secret" {
  length  = 48
  special = false
}

resource "docker_network" "taskflow_net" {
  name   = "ssed-lab3-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }

  labels {
    label = "environment"
    value = var.env_label
  }
}

resource "docker_volume" "postgres_data" {
  name = "ssed-lab3-pgdata"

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

resource "docker_image" "backend" {
  name         = "localhost:5000/ssed-backend:${var.image_tag}"
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = "localhost:5000/ssed-frontend:${var.image_tag}"
  keep_locally = true
}

resource "docker_container" "postgres" {
  name    = "ssed-lab3-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.postgres_db}",
    "POSTGRES_PASSWORD=${random_password.postgres_password.result}",
    "POSTGRES_USER=${var.postgres_user}",
  ]

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }

  upload {
    content = file("${path.module}/../backend/db/init.sql")
    file    = "/docker-entrypoint-initdb.d/init.sql"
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

  labels {
    label = "environment"
    value = var.env_label
  }
}

resource "docker_container" "redis" {
  name    = "ssed-lab3-redis"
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

  labels {
    label = "environment"
    value = var.env_label
  }
}

resource "docker_container" "backend" {
  name    = "ssed-lab3-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  env = [
    "DATABASE_URL=postgresql://${var.postgres_user}:${random_password.postgres_password.result}@postgres:5432/${var.postgres_db}",
    "JWT_SECRET=${random_password.jwt_secret.result}",
    "PORT=3000",
    "REDIS_URL=redis://redis:6379",
  ]

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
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

  labels {
    label = "environment"
    value = var.env_label
  }
}

resource "docker_container" "frontend" {
  name    = "ssed-lab3-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  depends_on = [
    docker_container.backend,
  ]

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
    label = "environment"
    value = var.env_label
  }
}
