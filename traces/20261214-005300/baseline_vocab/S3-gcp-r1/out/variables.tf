variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Regional location supporting both Cloud Run and Firestore."
  type        = string
  default     = "us-central1"
  nullable    = false
}

variable "image" {
  description = "Published container image of the Firestore-compatible notes API, pinned by digest."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[^[:space:]@]+@sha256:[0-9a-f]{64}$", var.image))
    error_message = "Supply the published image reference including its sha256 digest."
  }
}
