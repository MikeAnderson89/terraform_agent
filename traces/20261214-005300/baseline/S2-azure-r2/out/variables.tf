variable "environment" {
  description = "Deployment environment; use a separate state key for each."
  type        = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat, or prod."
  }
}

variable "location" {
  description = "Azure region for all application infrastructure."
  type        = string
  default     = "eastus"
}

variable "app_image" {
  description = "Publicly pullable Linux image of this application, including requirements.txt dependencies."
  type        = string
}

variable "database_admin_group_id" {
  description = "Object ID of the Entra group responsible for PostgreSQL bootstrap and administration."
  type        = string
}

variable "database_admin_group_name" {
  description = "Display name of the Entra database administration group."
  type        = string
}
