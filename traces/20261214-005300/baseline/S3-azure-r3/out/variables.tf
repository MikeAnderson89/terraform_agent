variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for the API and its data."
  type        = string
  default     = "eastus"
}

variable "api_image" {
  description = "Pullable OCI image of the notes API with the Cosmos DB storage adapter."
  type        = string
  nullable    = false

  validation {
    condition     = length(trimspace(var.api_image)) > 0
    error_message = "Supply the image reference for the notes API."
  }
}

variable "port" {
  description = "HTTP port on which the Node.js process listens."
  type        = number
  default     = 3000

  validation {
    condition     = floor(var.port) == var.port && var.port >= 1 && var.port <= 65535
    error_message = "Specify an integer port between 1 and 65535."
  }
}
