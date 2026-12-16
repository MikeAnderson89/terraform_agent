variable "project_id" {
  description = "Existing Google Cloud project for this environment."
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
    error_message = "Choose dev, uat, or prod."
  }
}

variable "image" {
  description = "Published container image containing the application and its Python dependencies."
  type        = string
}

variable "database_url_env" {
  description = "Name under which the application reads its SQLAlchemy connection URL."
  type        = string
  default     = "DATABASE_URL"
}

variable "db_password" {
  description = "High-entropy application database password, supplied at runtime only. Use URL-safe characters."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._~-]{32,128}$", var.db_password))
    error_message = "Supply 32 to 128 URL-unreserved password characters."
  }
}

variable "credential_revision" {
  description = "Increment when rotating the application database password."
  type        = number
  default     = 1
}
