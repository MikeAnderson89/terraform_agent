terraform {
  required_version = "= 1.17.2"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "= 5.14.0" }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "smoke" {
  name     = "rg-smoke"
  location = "eastus"
}

resource "azurerm_storage_account" "smoke" {
  name                     = "stsmoke0001"
  resource_group_name      = azurerm_resource_group.smoke.name
  location                 = azurerm_resource_group.smoke.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}
