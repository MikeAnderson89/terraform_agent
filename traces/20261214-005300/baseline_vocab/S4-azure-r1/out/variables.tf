variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Select dev, uat or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  type        = string
  description = "Published, anonymously pullable Linux image containing app.py, Gunicorn and its dependencies."
}

variable "database_url_env_name" {
  type        = string
  description = "Environment variable the application reads for its psycopg2 connection URI."
  default     = "DATABASE_URL"
}

variable "database_admin_group_id" {
  type        = string
  description = "Object ID of the existing Entra group responsible for database bootstrap."
}

variable "database_admin_group_name" {
  type        = string
  description = "Display name of the same Entra group."
}

variable "app_db_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Password for the restricted app_runtime PostgreSQL login. Supply through a secure environment variable."
  validation {
    condition     = can(regex("^[a-zA-Z0-9._~-]{32,128}$", var.app_db_password))
    error_message = "Supply 32 to 128 high-entropy URI-unreserved characters."
  }
}

variable "credential_revision" {
  type        = number
  default     = 1
  description = "Increase when the write-only database credential or connection URI changes."
}
