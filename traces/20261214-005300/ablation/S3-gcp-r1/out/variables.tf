variable "project_id" {
  description = "Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Location for both Cloud Run and Firestore."
  type        = string
  default     = "us-central1"
}

variable "image" {
  description = "Deployable notes API container image URI, preferably pinned by digest."
  type        = string
}
