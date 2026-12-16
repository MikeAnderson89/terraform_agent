variable "project_id" {
  description = "ID of the Google Cloud project for this environment."
  type        = string
}

variable "region" {
  description = "Region in which to run the web service."
  type        = string
  default     = "us-central1"
}

variable "environment" {
  description = "Environment suffix for the service and its runtime identity."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "container_image" {
  description = "Published container image containing the Flask application and Gunicorn."
  type        = string
}
