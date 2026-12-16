variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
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
  description = "Published container image of the Firestore-compatible notes API."
  type        = string
  nullable    = false
}
