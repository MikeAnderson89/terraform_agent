variable "project_id" {
  description = "Google Cloud project for this environment."
  type        = string
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  description = "Full registry reference to the built Flask application image."
  type        = string
}
