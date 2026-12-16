variable "environment" {
  description = "Deployment environment, used in Azure resource names."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the Container Apps environment and its resources."
  type        = string
  default     = "eastus"
}

variable "app_image" {
  description = "An anonymously pullable Linux container image containing the Flask application and its dependencies."
  type        = string
  nullable    = false
}
