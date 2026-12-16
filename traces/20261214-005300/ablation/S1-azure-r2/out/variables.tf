variable "stage" {
  type        = string
  description = "Deployment stage; also selects the existing rg-bakery-<stage> resource group."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.stage)
    error_message = "Select dev, uat, or prod."
  }
}

variable "image" {
  type        = string
  description = "Publicly pullable OCI image of the bakery application, preferably pinned by digest."
}
