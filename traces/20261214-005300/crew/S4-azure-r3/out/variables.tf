variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Select dev, uat or prod."
  }
}
variable "location" {
  type    = string
  default = "eastus"
}
variable "image" {
  type        = string
  description = "Pullable guestbook image reference, preferably pinned by digest."
}
variable "admin_password" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "database_url" {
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
  type        = number
  default     = 1
  description = "Increment when changing write-only credentials."
}
