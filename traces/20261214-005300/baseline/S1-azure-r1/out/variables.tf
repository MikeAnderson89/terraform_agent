variable "environment" {
  description = "Deployment environment used in resource names."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the Container Apps environment and its workload."
  type        = string
  default     = "eastus"
  nullable    = false
}

variable "web_image" {
  description = "An anonymously pullable Linux container image containing the Flask application and its dependencies."
  type        = string
  nullable    = false

  validation {
    condition     = length(trimspace(var.web_image)) > 0
    error_message = "Supply the application image reference."
  }
}
