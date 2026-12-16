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
}

variable "app_image" {
  description = "Pullable OCI image reference for the Flask application, without embedded credentials."
  type        = string
  nullable    = false
}
