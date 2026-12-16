variable "project_id" {
  description = "Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Region shared by Cloud Run, its subnet, and Cloud SQL."
  type        = string
  default     = "us-central1"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "image" {
  description = "Published Flask application image containing Gunicorn and app.py."
  type        = string
}

variable "database_url_env" {
  description = "Environment variable the application reads for its PostgreSQL URI."
  type        = string
  default     = "DATABASE_URL"
}

variable "database_password" {
  description = "Supply from a secure external credential source, never a tfvars file. Reuse the current value until rotation."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{32,128}$", var.database_password))
    error_message = "Supply a randomly generated, URI-safe password of 32 to 128 letters, digits, hyphens or underscores."
  }
}

variable "credential_revision" {
  description = "Increment when rotating the database password."
  type        = number
  default     = 1

  validation {
    condition     = var.credential_revision >= 1 && floor(var.credential_revision) == var.credential_revision
    error_message = "Use a positive integer revision."
  }
}
