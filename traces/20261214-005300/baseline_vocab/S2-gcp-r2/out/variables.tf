variable "project_id" {
  type        = string
  description = "Google Cloud project dedicated to this environment."
}

variable "region" {
  type        = string
  description = "Region for both Cloud Run and Cloud SQL."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Published application container image, preferably pinned by digest."
}

variable "db_url_env_name" {
  type        = string
  description = "Environment variable through which the application reads its PostgreSQL URL."
  default     = "DATABASE_URL"
}
