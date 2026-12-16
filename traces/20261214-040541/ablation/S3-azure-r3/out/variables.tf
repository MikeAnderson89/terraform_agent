variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "namespace" {
  description = "Globally distinguishing lowercase prefix for storage account naming."
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,14}$", var.namespace))
    error_message = "Use 3-15 lowercase alphanumeric characters starting with a letter."
  }
}

variable "image" {
  description = "Pullable public OCI image of the Azure Table-compatible notes service."
  type        = string
}
