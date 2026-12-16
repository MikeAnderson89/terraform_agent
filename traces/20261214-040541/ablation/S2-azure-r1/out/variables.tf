variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  description = "Pullable OCI image reference for the quote API, preferably pinned by digest."
  type        = string
}
