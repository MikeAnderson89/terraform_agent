variable "project_id" {
  type        = string
  description = "Dedicated project for this environment."
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  type        = string
  description = "Published notes API image with Firestore support."
}
