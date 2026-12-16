variable "environment" {
  description = "Deployment environment used in Azure resource names."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the application resources."
  type        = string
  default     = "eastus"
}

variable "app_image" {
  description = "Pullable Linux container image containing the Flask application and its Python dependencies."
  type        = string
  nullable    = false
}
