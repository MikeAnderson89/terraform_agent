variable "environment" {
  type        = string
  description = "Deployment environment."

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "location" {
  type        = string
  description = "Azure region supporting Container Apps and PostgreSQL Flexible Server."
  default     = "eastus"
}

variable "deployment_code" {
  type        = string
  description = "Organization-specific globally distinguishing name component."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,9}$", var.deployment_code))
    error_message = "Use 3 to 10 lowercase alphanumeric characters, starting with a letter."
  }
}

variable "image" {
  type        = string
  description = "Publicly pullable Linux container image containing app.py, Gunicorn and the application dependencies."
}

variable "database_admin_group_id" {
  type        = string
  description = "Object ID of the existing Microsoft Entra group responsible for database bootstrap."
}

variable "database_admin_group_name" {
  type        = string
  description = "Display name of the database administrator group."
}

variable "database_url_env_name" {
  type        = string
  default     = "DATABASE_URL"
  description = "Environment variable the application reads for its psycopg2 connection URI."
}

variable "app_db_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Password of the restricted flask_runtime SQL role. Supply from a secret store at runtime."

  validation {
    condition     = length(var.app_db_password) >= 20
    error_message = "Supply a strong runtime database password of at least 20 characters."
  }
}

variable "credential_revision" {
  type        = number
  default     = 1
  description = "Increment when changing the write-only application connection URI."
}
