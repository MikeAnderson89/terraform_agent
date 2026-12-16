variable "environment" {
  description = "Environment name used in Azure resource names."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the workload."
  type        = string
  default     = "eastus"
}

variable "app_image" {
  description = "Pullable Linux container image containing the Flask app and Gunicorn. Supply a release tag or digest."
  type        = string
  nullable    = false
}
