variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Select dev, uat or prod."
  }
}

variable "resource_group_name" {
  type        = string
  description = "Existing resource group for this environment."
}

variable "api_image" {
  type        = string
  description = "Publicly pullable Notes API image with the Azure Tables adapter."
}
