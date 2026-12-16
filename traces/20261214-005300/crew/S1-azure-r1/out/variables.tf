variable "app_image" {
  description = "Publicly pullable container image of the Flask site, preferably pinned by digest."
  type        = string
  nullable    = false
}

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}
