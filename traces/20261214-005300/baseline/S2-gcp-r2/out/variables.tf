variable "project_id" {
  description = "Existing Google Cloud project dedicated to this environment."
  type        = string
}

variable "region" {
  description = "Region for Cloud Run, its egress subnet, and Cloud SQL."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published container image containing app.py, Gunicorn, and the Python dependencies."
  type        = string
}

variable "database_url_env" {
  description = "Environment variable the application reads for its SQLAlchemy connection URL."
  type        = string
  default     = "DATABASE_URL"
}

variable "database_password" {
  description = "Postgres application login password, supplied through the deployment environment only."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.database_password) >= 24
    error_message = "Supply a randomly generated password of at least 24 characters."
  }
}

variable "credential_revision" {
  description = "Increment when rotating the database password."
  type        = number
  default     = 1

  validation {
    condition     = var.credential_revision >= 1 && floor(var.credential_revision) == var.credential_revision
    error_message = "Use a positive integer credential revision."
  }
}
