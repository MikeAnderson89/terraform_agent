variable "project_id" {
  type        = string
  description = "Target Google Cloud project, dedicated to this environment."
}

variable "region" {
  type        = string
  description = "Regional location supporting both Cloud Run and Firestore."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Published notes API image with the Firestore adapter."
}
