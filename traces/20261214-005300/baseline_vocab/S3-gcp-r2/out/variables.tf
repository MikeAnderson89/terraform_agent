variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Common region for Cloud Run and Firestore."
  type        = string
  default     = "us-central1"
  nullable    = false
}

variable "image" {
  description = "Published notes API container image with a Firestore storage adapter."
  type        = string
  nullable    = false
}
