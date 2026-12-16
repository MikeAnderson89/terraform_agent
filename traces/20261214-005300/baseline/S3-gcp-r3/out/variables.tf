variable "project_id" {
  description = "Google Cloud project dedicated to this environment."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Location supporting both Cloud Run and Firestore Native mode."
  type        = string
  default     = "us-central1"
  nullable    = false
}

variable "image" {
  description = "Published container image of the Firestore-backed notes API."
  type        = string
  nullable    = false
}
