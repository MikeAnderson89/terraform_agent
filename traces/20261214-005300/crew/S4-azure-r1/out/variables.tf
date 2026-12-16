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
  description = "Pullable guestbook container image, preferably pinned by digest."
  type        = string
}

variable "admin_password" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "guestbook_password" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "session_secret" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "credential_revision" {
  description = "Increase when rotating the write-only inputs."
  type        = number
  default     = 1
}
