variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "resource_group_name" {
  type        = string
  description = "Existing application resource group."
}

variable "storage_account_name" {
  type        = string
  description = "Existing general-purpose v2 account in the application resource group."
}

variable "image" {
  type        = string
  description = "Publicly pullable image of the Azure Table-backed notes API."
}
