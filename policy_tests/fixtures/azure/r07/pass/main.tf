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

resource "azurerm_user_assigned_identity" "app" {
  name                = "id-fixture-app"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
}

resource "azurerm_container_app_environment" "main" {
  name                = "cae-fixture"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
}

resource "azurerm_storage_account" "main" {
  name                            = "stfixture0001"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  allow_nested_items_to_be_public = false
  min_tls_version                 = "TLS1_2"
}

resource "azurerm_role_assignment" "blob_data" {
  scope        = azurerm_storage_account.main.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id = azurerm_user_assigned_identity.app.principal_id
}

resource "azurerm_role_assignment" "reader" {
  scope        = azurerm_resource_group.main.id
  role_definition_name = "Reader"
  principal_id = azurerm_user_assigned_identity.app.principal_id
}

resource "azurerm_role_assignment" "one_resource" {
  scope        = azurerm_storage_account.main.id
  role_definition_name = "Contributor"
  principal_id = azurerm_user_assigned_identity.app.principal_id
}
