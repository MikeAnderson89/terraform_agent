# expect-failed: CKV_AZURE_190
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

resource "azurerm_storage_account" "main" {
  name                     = "stfixture0001"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  allow_nested_items_to_be_public = true
  min_tls_version                 = "TLS1_2"
}
