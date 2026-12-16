variable "project_id" {
  description = "Existing Google Cloud project ID, distinct for each environment."
  type        = string
}

variable "region" {
  description = "Google Cloud region for the Cloud Run service."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published container image containing the Flask application and its Python dependencies."
  type        = string
}
