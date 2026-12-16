variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region supporting Container Apps and serverless Cosmos DB."
  type        = string
  default     = "eastus"
}

variable "app_image" {
  description = "Pullable Linux container image of the Azure-adapted notes API, preferably pinned by digest."
  type        = string
  nullable    = false
}

variable "port" {
  description = "HTTP listener port in the API image."
  type        = number
  default     = 3000

  validation {
    condition     = var.port >= 1 && var.port <= 65535 && floor(var.port) == var.port
    error_message = "Use an integer TCP port between 1 and 65535."
  }
}
