variable "project_id" {
  type        = string
  description = "Google Cloud project ID. Use a separate project per environment."
}

variable "region" {
  type        = string
  description = "Region for the service, its subnet and its database."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Pullable container image containing app.py, Gunicorn and the Python dependencies."
}

variable "database_url_env" {
  type        = string
  description = "Name under which the application reads its PostgreSQL connection URI."
  default     = "DATABASE_URL"
}
