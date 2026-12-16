variable "project_id" {
  type        = string
  description = "Google Cloud project ID for this environment."
}

variable "region" {
  type        = string
  description = "Google Cloud region for the Cloud Run service."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Published container image containing the Flask application and its Python dependencies."
}
