output "app_url" {
  description = "HTTP access URL for the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker bridge network created by Terraform"
  value       = docker_network.taskflow_net.name
}

output "container_names" {
  description = "Names of Terraform-managed TaskFlow containers"
  value = [
    docker_container.frontend.name,
    docker_container.backend.name,
    docker_container.postgres.name,
    docker_container.redis.name,
  ]
}
