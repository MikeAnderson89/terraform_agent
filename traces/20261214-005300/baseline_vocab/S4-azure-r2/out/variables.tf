variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "name_prefix" {
  type        = string
  description = "Installation-specific prefix for globally named Azure resources."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,13}$", var.name_prefix))
    error_message = "Use 3 to 14 lowercase alphanumeric characters, starting with a letter."
  }
}

variable "image" {
  type        = string
  description = "Anonymously pullable image containing app.py, Gunicorn and the Python dependencies."
}

variable "database_url_env_name" {
  type        = string
  default     = "DATABASE_URL"
  description = "Environment variable the application reads for its PostgreSQL URI."
}

variable "pg_admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Deployment-only password for the PostgreSQL administrator."
}

variable "pg_app_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Password for the restricted flask_runtime database login, also used when bootstrapping that login."
}

variable "admin_password_revision" {
  type    = number
  default = 1
}

variable "app_password_revision" {
  type    = number
  default = 1
}
