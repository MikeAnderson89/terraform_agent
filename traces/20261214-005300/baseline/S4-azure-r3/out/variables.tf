variable "environment" {
  type        = string
  description = "Environment deployed into the selected backend state."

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

variable "app_image" {
  type        = string
  description = "An anonymously pullable image of this application, including Gunicorn and the Python dependencies."
}

variable "database_url_env_name" {
  type        = string
  default     = "DATABASE_URL"
  description = "Environment variable the application reads for its PostgreSQL URI."
}

variable "database_admin_password" {
  type        = string
  sensitive   = true
  description = "PostgreSQL administrator credential, supplied by the deployment secret store; not given to the web service."
}
