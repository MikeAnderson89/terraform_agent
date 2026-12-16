variable "environment" {
  description = "Deployment stage used in Azure resource names."
  type        = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "image" {
  description = "Publicly pullable container image for the bakery site, preferably pinned by digest."
  type        = string
}
