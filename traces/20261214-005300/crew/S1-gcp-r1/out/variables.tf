variable "project_id" {
  description = "Dedicated Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Cloud Run deployment region."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published container image of the Flask application."
  type        = string
}
