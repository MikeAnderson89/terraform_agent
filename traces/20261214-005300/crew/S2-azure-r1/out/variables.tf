variable "environment" {
  type        = string
  description = "Deployment environment used in resource names."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "location" {
  type        = string
  description = "Azure region for the API."
  default     = "eastus"
}

variable "image" {
  type        = string
  description = "Publicly pullable OCI image of the quote API, preferably pinned by digest."
}
