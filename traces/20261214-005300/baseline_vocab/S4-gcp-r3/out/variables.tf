variable "project_id" {
  description = "Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Region shared by Cloud Run, its subnet and Cloud SQL."
  type        = string
  default     = "us-central1"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "image" {
  description = "Published container image containing the application and its Python dependencies."
  type        = string
}

variable "database_url_env" {
  description = "Environment variable from which the application reads a PostgreSQL URI."
  type        = string
  default     = "DATABASE_URL"
}

variable "db_password" {
  description = "Database password supplied by the deployment secret system. Not persisted in state."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = can(regex("^[a-zA-Z0-9._~-]{32,128}$", var.db_password))
    error_message = "Supply a randomly generated password of 32 to 128 URI-unreserved characters."
  }
}

variable "credential_revision" {
  description = "Increment when changing db_password to update both write-only destinations."
  type        = number
  default     = 1

  validation {
    condition     = var.credential_revision >= 1 && floor(var.credential_revision) == var.credential_revision
    error_message = "Use a positive integer revision."
  }
}
