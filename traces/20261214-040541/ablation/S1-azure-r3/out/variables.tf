variable "environment" {
  type        = string
  description = "Deployment environment."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat or prod."
  }
}

variable "image" {
  type        = string
  description = "Publicly pullable image of the packaged Flask application."
}

variable "location" {
  type    = string
  default = "eastus"
}
