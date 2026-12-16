terraform {
  backend "azurerm" {
    resource_group_name  = "replace-state-rg"
    storage_account_name = "replacetfstateaccount"
    container_name       = "tfstate"
    key                  = "entries.tfstate"
    use_azuread_auth     = true
  }
}
