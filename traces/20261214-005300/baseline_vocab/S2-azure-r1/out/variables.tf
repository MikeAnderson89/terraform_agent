variable "environment" {
  description = "Deployment environment; use a separate backend key for each."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region supporting Container Apps and PostgreSQL Flexible Server."
  type        = string
  default     = "eastus"
}

variable "image" {
  description = "Pullable application image containing app.py, gunicorn and the Python dependencies."
  type        = string
}

variable "db_admin_group_id" {
  description = "Object ID of an existing Entra group for database administration."
  type        = string
}

variable "db_admin_group_name" {
  description = "Display name of that Entra group."
  type        = string
}

variable "database_url_env" {
  description = "Environment variable through which the application reads its PostgreSQL URL."
  type        = string
  default     = "DATABASE_URL"
}
