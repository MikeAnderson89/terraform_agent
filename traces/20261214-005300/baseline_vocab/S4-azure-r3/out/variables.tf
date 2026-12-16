variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Use dev, uat or prod."
  }
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "namespace" {
  type        = string
  description = "Organization-specific prefix for globally named resources."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,10}$", var.namespace))
    error_message = "Use 3 to 11 lowercase alphanumeric characters beginning with a letter."
  }
}

variable "app_image" {
  type        = string
  description = "Published, anonymously pullable Linux image containing the application and its dependencies."
}

variable "database_url_env" {
  type        = string
  description = "Environment variable from which the application reads its PostgreSQL URI."
  default     = "DATABASE_URL"
}

variable "admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Bootstrap administrator password from the deployment credential manager."
}

variable "admin_password_version" {
  type    = number
  default = 1
}

variable "app_db_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Password for the restricted webapp database role; supplied by the deployment credential manager."

  validation {
    condition     = can(regex("^[A-Za-z0-9._~-]{24,100}$", var.app_db_password))
    error_message = "Generate a 24-100 character password using URI-unreserved characters."
  }
}

variable "app_db_password_version" {
  type    = number
  default = 1
}
