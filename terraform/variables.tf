variable "frontend_port" {
  description = "Host port mapped to the TaskFlow Nginx frontend container"
  type        = number
  default     = 8088
}

variable "image_tag" {
  description = "Published TaskFlow image version tag"
  type        = string
  default     = "1.0.0"
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "postgres_user" {
  description = "PostgreSQL user name"
  type        = string
  default     = "taskflow_user"
}

variable "env_label" {
  description = "Environment label attached to provisioned Docker resources"
  type        = string
  default     = "lab3-iac-v2"
}
