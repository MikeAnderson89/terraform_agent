variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}
variable "location" {
  type    = string
  default = "eastus"
}
variable "image" {
  type        = string
  description = "Pullable guestbook image including gunicorn and app.py."
}
variable "admin_password" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "app_db_password" {
  type      = string
  sensitive = true
  ephemeral = true
  validation {
    condition     = can(regex("^[A-Za-z0-9._~-]{32,}$", var.app_db_password))
    error_message = "Use at least 32 random URI-unreserved characters."
  }
}
variable "session_key" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "secret_generation" {
  type        = number
  default     = 1
  description = "Increment when rotating write-only inputs."
}
