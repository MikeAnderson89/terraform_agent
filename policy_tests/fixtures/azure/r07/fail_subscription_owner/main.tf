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

resource "azurerm_role_assignment" "broad" {
  scope        = "/subscriptions/00000000-0000-0000-0000-000000000000"
  role_definition_name = "Owner"
  principal_id = azurerm_user_assigned_identity.app.principal_id
}
