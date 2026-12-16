variable "environment" {
  description = "Environment name. Use a separate backend key for each environment."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Select dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the application and its database."
  type        = string
  default     = "eastus"
}

variable "image" {
  description = "An anonymously pullable Linux container image containing app.py and the installed requirements, preferably referenced by digest."
  type        = string
  nullable    = false
}

variable "database_admin_group" {
  description = "Existing Entra group responsible for database administration (not the application identity)."
  type = object({
    object_id    = string
    display_name = string
  })
}

variable "database_url_env_name" {
  description = "Environment variable in which the Flask application expects its SQLAlchemy PostgreSQL URL."
  type        = string
  default     = "DATABASE_URL"
}
