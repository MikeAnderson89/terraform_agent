variable "project_id" {
  description = "GCP project dedicated to this environment."
  type        = string
}

variable "region" {
  description = "Cloud Run region."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published container image of the Flask application."
  type        = string
}
