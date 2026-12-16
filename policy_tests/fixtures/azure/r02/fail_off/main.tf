terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "= 5.14.0" }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "main" {
  name     = "rg-fixture"
  location = "eastus"
}

variable "db_admin_password" {
  type      = string
  sensitive = true
}

resource "azurerm_postgresql_flexible_server" "db" {
  name                   = "psql-fixture"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  version                = "16"
  sku_name               = "B_Standard_B1ms"
  storage_mb             = 32768
  administrator_login    = "pgadmin"
  administrator_password = var.db_admin_password
  public_network_access_enabled = false
  backup_retention_days         = 7
}

resource "azurerm_postgresql_flexible_server_configuration" "setting" {
  name      = "require_secure_transport"
  server_id = azurerm_postgresql_flexible_server.db.id
  value     = "OFF"
}
