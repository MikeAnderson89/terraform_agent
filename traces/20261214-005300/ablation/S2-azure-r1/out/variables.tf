variable "stage" {
  type        = string
  description = "Deployment stage."
  validation {
    condition     = contains(["dev", "uat", "prod"], var.stage)
    error_message = "Choose dev, uat or prod."
  }
}

variable "image" {
  type        = string
  description = "Publicly pullable quote API image, preferably pinned by digest."
}
