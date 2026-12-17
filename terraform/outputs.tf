output "app_url" {
  description = "Localhost URL to access the Terraform-provisioned TaskFlow frontend"
  value       = "http://127.0.0.1:${var.frontend_host_port}"
}

output "network_name" {
  description = "Docker bridge network created by Terraform"
  value       = docker_network.taskflow_net.name
}
