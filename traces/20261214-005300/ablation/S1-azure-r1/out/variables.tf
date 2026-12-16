variable "environment" {
  type        = string
  description = "Deployment stage; selects the existing rg-bakery-<stage> resource group."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "image" {
  type        = string
  description = "Pullable OCI image for the bakery site, including a release tag or digest."
}
