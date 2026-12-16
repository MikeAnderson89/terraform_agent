variable "project_id" {
  type        = string
  description = "Dedicated Google Cloud project for this environment."
}

variable "region" {
  type        = string
  description = "Regional location supported by Cloud Run and Firestore."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Deployable Notes API container image reference, preferably pinned by digest."
}
