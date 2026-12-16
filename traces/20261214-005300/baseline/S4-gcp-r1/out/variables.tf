variable "project_id" {
  description = "Existing Google Cloud project dedicated to this environment."
  type        = string
}

variable "region" {
  description = "Region shared by Cloud Run, its subnet, and Cloud SQL."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published application image, preferably identified by digest."
  type        = string
}

variable "dsn_env_name" {
  description = "Environment variable the application reads for its PostgreSQL connection URI."
  type        = string
  default     = "DATABASE_URL"
}

variable "db_password" {
  description = "Database password supplied by the deployment secret store; never set in a file."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false

  validation {
    condition     = length(var.db_password) >= 24
    error_message = "Supply a randomly generated password of at least 24 characters."
  }
}

variable "credential_revision" {
  description = "Increment when rotating db_password to update both write-only destinations."
  type        = number
  default     = 1
}
