variable "environment" {
  description = "Environment deployed by this state."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the API and its data."
  type        = string
  default     = "eastus"
}

variable "api_image" {
  description = "An anonymously pullable image of the Azure-adapted notes API, preferably pinned by digest."
  type        = string
  nullable    = false
}

variable "api_port" {
  description = "HTTP port on which the container listens on all interfaces."
  type        = number
  default     = 3000

  validation {
    condition     = var.api_port >= 1 && var.api_port <= 65535 && floor(var.api_port) == var.api_port
    error_message = "Use an integer port between 1 and 65535."
  }
}
