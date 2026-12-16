variable "environment" {
  type        = string
  description = "Deployment environment."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  type        = string
  description = "Publicly pullable image containing the Flask application."
}
