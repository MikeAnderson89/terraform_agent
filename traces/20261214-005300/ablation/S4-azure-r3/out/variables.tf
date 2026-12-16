variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "uat", "prod"], var.environment)
    error_message = "Select dev, uat or prod."
  }
}

variable "prefix" {
  type = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,13}$", var.prefix))
    error_message = "Use 3 to 14 lowercase alphanumeric characters starting with a letter."
  }
}

variable "resource_group_name" {
  type = string
}
variable "app_subnet_id" {
  type = string
}
variable "db_subnet_id" {
  type = string
}
variable "private_dns_zone_id" {
  type = string
}
variable "image" {
  type = string
}
variable "admin_password" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "runtime_password" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "session_secret" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "rotation_version" {
  type    = number
  default = 1
}
