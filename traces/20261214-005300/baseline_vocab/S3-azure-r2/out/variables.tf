variable "environment" {
  description = "Deployment environment; use the matching backend state key."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Environment must be dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the API and its notes store."
  type        = string
  default     = "eastus"
}

variable "api_image" {
  description = "Pullable Linux container image of the notes API with the Azure storage adapter."
  type        = string
  nullable    = false
}

variable "api_port" {
  description = "Port on which the Express process listens inside the container."
  type        = number
  default     = 3000

  validation {
    condition     = var.api_port >= 1 && var.api_port <= 65535 && floor(var.api_port) == var.api_port
    error_message = "The API port must be an integer from 1 through 65535."
  }
}
