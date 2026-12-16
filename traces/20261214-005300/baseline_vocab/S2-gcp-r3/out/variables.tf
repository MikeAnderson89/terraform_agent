variable "project_id" {
  type        = string
  description = "Dedicated GCP project for this environment."
}

variable "region" {
  type        = string
  description = "Region for Cloud Run, its subnet and Cloud SQL."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Published container image containing app.py, Gunicorn and the application dependencies."
}

variable "database_url_env" {
  type        = string
  description = "Environment variable from which the application reads its PostgreSQL URL."
  default     = "DATABASE_URL"
}

variable "db_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false
  description = "Supply from a secure environment variable, not a file. Use a randomly generated URL-safe password."

  validation {
    condition     = can(regex("^[A-Za-z0-9._~-]{32,128}$", var.db_password))
    error_message = "Use 32 to 128 unreserved URL characters so the password is safe in a PostgreSQL URI."
  }
}

variable "credential_revision" {
  type        = number
  default     = 1
  description = "Increase when rotating db_password to update both write-only values."

  validation {
    condition     = var.credential_revision >= 1 && floor(var.credential_revision) == var.credential_revision
    error_message = "Use a positive integer."
  }
}
