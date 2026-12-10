variable "subscription_id" {
  description = "Subscription that holds every resource in this repo."
  type        = string
}

variable "tenant_id" {
  description = "Entra tenant that owns the Key Vault."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "eastus"
}

variable "environment" {
  description = "Environment name: dev, uat or prod."
  type        = string
}
