variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  type        = string
  description = "Pullable image containing app.py, Gunicorn and the application dependencies."
}

variable "database_admin_group_id" {
  type        = string
  description = "Object ID of the Entra group responsible for PostgreSQL administration."
}

variable "database_admin_group_name" {
  type        = string
  description = "Display name of the database administrator group."
}

variable "database_password" {
  type        = string
  ephemeral   = true
  sensitive   = true
  description = "Password for the non-administrative flask_app database login; inject from the deployment secret manager."
}

variable "credential_revision" {
  type        = number
  default     = 1
  description = "Increase when rotating the application database credential."
}
