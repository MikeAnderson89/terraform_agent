variable "environment" {
  type        = string
  description = "Deployment environment."

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat, or prod."
  }
}

variable "namespace" {
  type        = string
  description = "Globally distinctive naming prefix for PostgreSQL and Key Vault."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.namespace))
    error_message = "Use 3 to 12 lowercase letters or digits, starting with a letter."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "image" {
  type        = string
  description = "Pullable application image including Gunicorn, dependencies, and app.py. Use an immutable image digest."
}

variable "postgres_admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "PostgreSQL bootstrap administrator password, supplied at runtime."
}

variable "postgres_admin_password_version" {
  type        = number
  default     = 1
  description = "Increment when changing the bootstrap password."
}
