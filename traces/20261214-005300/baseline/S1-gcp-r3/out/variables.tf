variable "project_id" {
  description = "Google Cloud project ID for this environment."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Cloud Run deployment region."
  type        = string
  default     = "us-central1"
  nullable    = false
}

variable "app_image" {
  description = "Published container image containing the Flask application and its dependencies."
  type        = string
  nullable    = false
}
