variable "prefix" {
  type        = string
  description = "Globally distinctive lowercase name prefix, shared across environments."
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,14}$", var.prefix))
    error_message = "Use 3-15 lowercase letters or digits, starting with a letter."
  }
}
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
  description = "Pullable guestbook container image, preferably pinned by digest."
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
variable "credential_version" {
  type    = number
  default = 1
}
