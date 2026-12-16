terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "= 5.14.0" }
    random  = { source = "hashicorp/random", version = "= 3.9.1" }
  }
}

provider "azurerm" {
  features {}
}

resource "random_password" "db" {
  length  = 32
  special = false
}

resource "azurerm_resource_group" "main" {
  name     = "rg-fixture"
  location = "eastus"
}

resource "azurerm_key_vault" "main" {
  name                       = "kv-fixture-0001"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = azurerm_resource_group.main.location
  tenant_id                  = "00000000-0000-0000-0000-000000000000"
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = true
}

resource "azurerm_key_vault_secret" "database_url" {
  name         = "database-url"
  key_vault_id = azurerm_key_vault.main.id
  value        = "postgresql://${var.db_user}:${replace(urlencode(var.db_password), "+", "%20")}@${var.db_host}:5432/${var.db_name}?sslmode=require"
}

variable "db_user" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_host" {
  type = string
}

variable "db_name" {
  type = string
}
