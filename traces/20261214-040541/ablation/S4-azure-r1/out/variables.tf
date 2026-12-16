variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Choose dev, uat or prod."
  }
}
variable "namespace" {
  type = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.namespace))
    error_message = "Use a globally distinct 3-12 character lowercase alphanumeric prefix starting with a letter."
  }
}
variable "location" {
  type    = string
  default = "eastus"
}
variable "image" {
  type = string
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
variable "credential_version" {
  type    = number
  default = 1
}
