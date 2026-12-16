variable "prefix" {
  type = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,16}$", var.prefix))
    error_message = "Use 3 to 17 lowercase alphanumeric characters starting with a letter."
  }
}
variable "resource_group_name" { type = string }
variable "app_subnet_id" { type = string }
variable "postgres_subnet_id" { type = string }
variable "postgres_dns_zone_id" { type = string }
variable "image" { type = string }
variable "admin_password" {
  type      = string
  sensitive = true
  ephemeral = true
}
variable "database_password" {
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
