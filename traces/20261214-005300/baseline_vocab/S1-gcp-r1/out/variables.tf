variable "project_id" {
  description = "Google Cloud project in which to deploy the service."
  type        = string
}

variable "region" {
  description = "Cloud Run deployment region."
  type        = string
  default     = "us-central1"
}

variable "environment" {
  description = "Environment suffix for the service and its runtime identity."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "image" {
  description = "Published container image containing the Flask application and Gunicorn."
  type        = string
}
