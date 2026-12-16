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
  type        = string
  description = "Pullable container image of the quote API, preferably pinned by digest."
}
