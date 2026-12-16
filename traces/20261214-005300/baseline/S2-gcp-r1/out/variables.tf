variable "project_id" {
  description = "Existing Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Region for Cloud Run, its subnet and Cloud SQL."
  type        = string
  default     = "us-central1"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Select dev, uat or prod."
  }
}

variable "image" {
  description = "Pullable container image containing the Flask application and its Python dependencies."
  type        = string
}

variable "db_password" {
  description = "Supply from a secure runtime input, not a tfvars file. Use a randomly generated URL-safe password."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._~-]{32,}$", var.db_password))
    error_message = "Use at least 32 URI-unreserved characters."
  }
}

variable "credential_revision" {
  description = "Increment when rotating the database password."
  type        = number
  default     = 1
}
