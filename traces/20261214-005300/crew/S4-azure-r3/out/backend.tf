terraform {
  backend "azurerm" {
    resource_group_name  = "replace-state-rg"
    storage_account_name = "replacetfstate"
    container_name       = "tfstate"
    key                  = "guestbook.tfstate"
    use_azuread_auth     = true
  }
}
