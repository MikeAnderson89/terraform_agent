variable "project_id" {
  description = "Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Region for Cloud Run, its subnet and Cloud SQL."
  type        = string
  default     = "us-central1"
}

variable "environment" {
  description = "Environment suffix for resource names."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat or prod."
  }
}

variable "image" {
  description = "Deployable Linux container image containing the Flask application and its Python dependencies."
  type        = string
}

variable "database_url_env" {
  description = "Environment variable from which the application reads its PostgreSQL connection URI."
  type        = string
  default     = "DATABASE_URL"
}
