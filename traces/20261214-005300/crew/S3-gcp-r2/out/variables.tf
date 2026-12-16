variable "project_id" {
  type        = string
  description = "Google Cloud project dedicated to this environment."
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  type        = string
  description = "Deployable container image of the Firestore-backed notes API."
}
