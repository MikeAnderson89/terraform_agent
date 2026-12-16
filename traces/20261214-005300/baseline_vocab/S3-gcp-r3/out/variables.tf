variable "project_id" {
  description = "Google Cloud project dedicated to this application environment."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Region supporting both Cloud Run and Firestore."
  type        = string
  default     = "us-central1"
  nullable    = false
}

variable "image" {
  description = "Published notes API container image with a Firestore-backed storage adapter."
  type        = string
  nullable    = false
}
