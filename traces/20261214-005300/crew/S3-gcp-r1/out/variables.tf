variable "project_id" {
  description = "Dedicated Google Cloud project for this environment."
  type        = string
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  description = "Published container image for the Firestore-compatible notes API."
  type        = string
}
