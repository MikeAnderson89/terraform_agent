variable "project_id" {
  type        = string
  description = "Google Cloud project for this environment."
}

variable "region" {
  type        = string
  description = "Cloud Run region."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Published container image for the Flask quote API; prefer a digest reference."
}
