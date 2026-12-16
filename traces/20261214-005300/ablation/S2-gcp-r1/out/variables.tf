variable "project_id" {
  description = "Google Cloud project hosting the service."
  type        = string
}

variable "region" {
  description = "Cloud Run region."
  type        = string
  default     = "us-central1"
}

variable "container_image" {
  description = "Published container image for the quote API, preferably pinned by digest."
  type        = string
}
