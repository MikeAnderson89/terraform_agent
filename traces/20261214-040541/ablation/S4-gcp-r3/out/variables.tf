variable "project_id" {
  type        = string
  description = "Dedicated environment project ID."
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  type        = string
  description = "Published guestbook container image reference."
}
