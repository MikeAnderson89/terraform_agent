variable "stage" {
  description = "Deployment stage used in resource names."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.stage)
    error_message = "Use dev, uat, or prod."
  }
}

variable "resource_group_name" {
  description = "Existing Azure resource group for this stage."
  type        = string
}

variable "app_image" {
  description = "Pullable OCI image of the quote API listening on port 8080."
  type        = string
}
