variable "environment" {
  type        = string
  description = "Deployment environment."

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  type        = string
  description = "Azure region for the API and its database."
  default     = "eastus"
}

variable "image" {
  type        = string
  description = "An anonymously pullable image of the notes API with the Cosmos DB adapter. Prefer an immutable digest."
}

variable "port" {
  type        = number
  default     = 3000
  description = "HTTP port on which the image listens."

  validation {
    condition     = var.port == floor(var.port) && var.port >= 1 && var.port <= 65535
    error_message = "The port must be an integer from 1 to 65535."
  }
}
