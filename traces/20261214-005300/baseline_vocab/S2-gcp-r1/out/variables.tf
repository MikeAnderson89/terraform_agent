variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
  type        = string
}

variable "region" {
  description = "Region shared by the service, its subnet and PostgreSQL."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published application image containing app.py, Gunicorn and the Python dependencies."
  type        = string
}

variable "database_url_env" {
  description = "Name under which the application expects the PostgreSQL connection URL."
  type        = string
  default     = "DATABASE_URL"
}

variable "db_password" {
  description = "URL-safe database password from the deployment secret source. Supply via TF_VAR_db_password."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._~-]{32,128}$", var.db_password))
    error_message = "Use 32 to 128 URL-unreserved ASCII characters."
  }
}

variable "credential_revision" {
  description = "Increase when changing the password so both write-only values are updated."
  type        = number
  default     = 1

  validation {
    condition     = var.credential_revision >= 1 && floor(var.credential_revision) == var.credential_revision
    error_message = "The revision must be a positive integer."
  }
}
