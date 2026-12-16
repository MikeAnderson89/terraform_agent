variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
  type        = string
}

variable "region" {
  description = "Region for the service, subnet and database."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Existing container image containing the application and its Python dependencies."
  type        = string
}

variable "database_url_env" {
  description = "Application environment variable that accepts a libpq PostgreSQL URI."
  type        = string
  default     = "DATABASE_URL"

  validation {
    condition     = can(regex("^[A-Za-z_][A-Za-z0-9_]*$", var.database_url_env))
    error_message = "Use an environment variable name, not a connection string."
  }
}

variable "db_password" {
  description = "High-entropy application database password supplied by the deployment credential store."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = length(var.db_password) >= 24
    error_message = "Supply a generated password of at least 24 characters."
  }
}

variable "credential_revision" {
  description = "Increment when changing the externally supplied database password."
  type        = number
  default     = 1

  validation {
    condition     = var.credential_revision >= 1 && floor(var.credential_revision) == var.credential_revision
    error_message = "The revision must be a positive integer."
  }
}
