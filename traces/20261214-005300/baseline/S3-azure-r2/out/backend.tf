terraform {
  backend "azurerm" {
    resource_group_name  = "replace-with-state-resource-group"
    storage_account_name = "replacewithstateaccount"
    container_name       = "tfstate"
    key                  = "notes-api/dev.tfstate"
    use_azuread_auth     = true
  }
}
