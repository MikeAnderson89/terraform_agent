terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "= 5.14.0" }
    azuread = { source = "hashicorp/azuread", version = "= 3.10.0" }
  }
}

provider "azurerm" {
  features {}
}

resource "azuread_application" "app" {
  display_name = "fixture-app"
}

resource "azuread_application_password" "app" {
  application_id = azuread_application.app.id
}
