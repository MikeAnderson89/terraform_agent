variable "environment" {
  description = "Deployment environment used in Azure resource names."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the application and its supporting resources."
  type        = string
  default     = "eastus"
}

variable "app_image" {
  description = "Pullable Linux container image containing the Flask application and its dependencies."
  type        = string
  nullable    = false

  validation {
    condition     = length(trimspace(var.app_image)) > 0
    error_message = "Supply the image reference for the packaged application."
  }
}
