variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
  type        = string
}

variable "region" {
  description = "Cloud Run deployment region."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Published container image of the Harbor Lane site, preferably pinned by digest."
  type        = string
}
