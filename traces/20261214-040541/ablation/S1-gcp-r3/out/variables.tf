variable "project_id" {
  description = "Target Google Cloud project ID (one project per environment)."
  type        = string
}

variable "region" {
  description = "Cloud Run region."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Pullable container image containing the Flask site."
  type        = string
}
