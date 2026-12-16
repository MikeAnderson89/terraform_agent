variable "project_id" {
  type        = string
  description = "Target Google Cloud project. Use a separate project per environment."
}

variable "region" {
  type        = string
  description = "Region supporting both Cloud Run and Firestore."
  default     = "us-central1"
}

variable "image" {
  type        = string
  description = "Published notes API image with Firestore support."
}
