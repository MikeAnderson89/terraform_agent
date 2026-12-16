variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}
variable "prefix" {
  description = "Globally distinctive lowercase naming prefix."
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.prefix))
    error_message = "Use 3-12 lowercase letters/digits starting with a letter."
  }
}
variable "location" {
  type    = string
  default = "eastus"
}
variable "image" {
  description = "Pullable guestbook image reference (prefer an immutable digest)."
  type        = string
}
variable "admin_password" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "app_password" {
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
  type    = number
  default = 1
}
