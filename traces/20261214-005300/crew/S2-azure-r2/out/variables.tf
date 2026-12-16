variable "environment" {
  type        = string
  description = "Deployment environment."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  type        = string
  description = "Publicly pullable image of the quote service, preferably pinned by digest."
}
