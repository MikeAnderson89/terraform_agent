# State lives in a storage account created outside this repo. Replace the names before the first init.
terraform {
  backend "azurerm" {
    resource_group_name  = "replace-with-state-resource-group"
    storage_account_name = "replacewithstateaccount"
    container_name       = "tfstate"
    key                  = "fixture-app.tfstate"
  }
}
