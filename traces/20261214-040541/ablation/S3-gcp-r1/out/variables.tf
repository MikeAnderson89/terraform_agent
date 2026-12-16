variable "project_id" {
  type        = string
  description = "Dedicated Google Cloud project for this environment."
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  type        = string
  description = "Full URI of the published Firestore-compatible notes API image."
}
