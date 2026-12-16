variable "stage" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.stage)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "container_image" {
  type        = string
  description = "Pullable image reference for the quote API, preferably pinned by digest."
}
