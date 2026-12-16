variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  description = "Publicly pullable image of the Table Storage version of the notes API."
  type        = string
}
