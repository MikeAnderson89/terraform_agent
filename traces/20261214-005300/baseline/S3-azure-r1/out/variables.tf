variable "environment" {
  description = "Deployment environment; use the matching remote state key."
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

variable "api_image" {
  description = "Pullable OCI image of the notes API adapted to the Cosmos DB contract in README.md."
  type        = string
  nullable    = false
}

variable "api_port" {
  description = "HTTP port on which the image listens inside the container."
  type        = number
  default     = 3000

  validation {
    condition     = floor(var.api_port) == var.api_port && var.api_port >= 1 && var.api_port <= 65535
    error_message = "Use an integer port between 1 and 65535."
  }
}
