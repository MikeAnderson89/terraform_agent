variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "resource_group_name" {
  description = "Existing resource group for this deployment."
  type        = string
}

variable "image" {
  description = "Publicly pullable notes API image with Azure Table support."
  type        = string
}
