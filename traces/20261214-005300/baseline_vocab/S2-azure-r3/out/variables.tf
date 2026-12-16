variable "environment" {
  description = "Deployment environment; use a separate backend key for each."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  description = "Pullable application image containing app.py, Gunicorn and requirements.txt dependencies."
  type        = string
}

variable "postgres_admin_password" {
  description = "PostgreSQL bootstrap administrator password from the deployment secret manager."
  type        = string
  sensitive   = true
  ephemeral   = true
}

variable "app_db_password" {
  description = "Password of the limited PostgreSQL login flask_app, not the administrator."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = can(regex("^[A-Za-z0-9._~-]{32,128}$", var.app_db_password))
    error_message = "Supply 32 to 128 random URL-unreserved characters for the application login."
  }
}

variable "admin_password_version" {
  type        = number
  default     = 1
  description = "Increment when changing the PostgreSQL administrator password."
}

variable "app_password_version" {
  type        = number
  default     = 1
  description = "Increment when changing the application database password."
}
