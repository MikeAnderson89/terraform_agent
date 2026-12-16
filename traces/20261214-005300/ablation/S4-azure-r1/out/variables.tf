variable "environment" {
  type = string
}

variable "prefix" {
  description = "Globally distinctive lowercase alphanumeric name prefix, starting with a letter (3-12 characters)."
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.prefix))
    error_message = "Use 3-12 lowercase alphanumeric characters starting with a letter."
  }
}

variable "resource_group_name" {
  type = string
}

variable "app_subnet_id" {
  type = string
}

variable "postgres_subnet_id" {
  type = string
}

variable "postgres_dns_zone_id" {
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

variable "app_secrets" {
  description = "Session signing key and connection URI for a restricted guestbook database login."
  type        = object({ session = string, database = string })
  sensitive   = true
  ephemeral   = true
}

variable "credential_revision" {
  type    = number
  default = 1
}
