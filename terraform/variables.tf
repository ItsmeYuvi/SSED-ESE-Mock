variable "frontend_image" {
  description = "Container image for the TaskFlow frontend"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Container image for the TaskFlow backend"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "frontend_host_port" {
  description = "Host port exposed for the TaskFlow frontend"
  type        = number
  default     = 8082
}

variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "lab3"
}
