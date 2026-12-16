variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
  type        = string
}

variable "region" {
  description = "Cloud Run region."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published container image for the Flask quote API."
  type        = string
}
