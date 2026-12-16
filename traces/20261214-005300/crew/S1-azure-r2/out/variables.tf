variable "environment" {
  type        = string
  description = "Deployment environment."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "location" {
  type        = string
  description = "Azure region for the application."
  default     = "eastus"
}

variable "image" {
  type        = string
  description = "Publicly pullable container image built from the Flask application."
}
