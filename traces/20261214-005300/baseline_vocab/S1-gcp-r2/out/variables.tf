variable "project_id" {
  description = "Google Cloud project in which to deploy the service."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Cloud Run deployment region."
  type        = string
  default     = "us-central1"
  nullable    = false
}

variable "environment" {
  description = "Environment suffix for the service and its runtime identity."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "container_image" {
  description = "Registry reference for the built Flask application image."
  type        = string
  nullable    = false
}
