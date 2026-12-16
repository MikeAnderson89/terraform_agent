variable "environment" {
  type        = string
  description = "Deployment environment."

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat or prod."
  }
}

variable "installation" {
  type        = string
  description = "Globally distinctive lowercase installation label used in DNS and vault names."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,12}$", var.installation))
    error_message = "Use 3 to 13 lowercase letters or digits, beginning with a letter."
  }
}

variable "location" {
  type        = string
  default     = "eastus"
  description = "Azure region for the application and database."
}

variable "app_image" {
  type        = string
  description = "Anonymously pullable Linux image containing app.py and the installed requirements."
}

variable "database_env_name" {
  type        = string
  default     = "DATABASE_URL"
  description = "Environment variable through which the application receives its psycopg2 connection URI."
}

variable "database_admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Bootstrap administrator password supplied by the operator's secret store."
}

variable "admin_password_version" {
  type        = number
  default     = 1
  description = "Increment when changing the write-only administrator password."
}

variable "database_url" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "TLS PostgreSQL URI for the application's restricted database login, supplied outside the repository."
}

variable "database_url_version" {
  type        = number
  default     = 1
  description = "Increment when changing the write-only application connection URI."
}
