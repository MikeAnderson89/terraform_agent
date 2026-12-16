variable "project_id" {
  description = "Existing Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Cloud Run deployment region."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Pullable container image containing the bakery Flask application."
  type        = string
}
