variable "project_id" {
  type = string
}

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  type        = string
  description = "Published guestbook container image."
}

variable "network" {
  type        = string
  description = "Name of an existing VPC in the project with private services access."
}

variable "subnetwork" {
  type        = string
  description = "Name of a subnet in the region for Cloud Run direct VPC egress."
}
