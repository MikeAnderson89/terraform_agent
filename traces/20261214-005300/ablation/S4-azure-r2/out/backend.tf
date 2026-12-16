terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "replacetfstateaccount"
    container_name       = "tfstate"
    key                  = "application.tfstate"
    use_azuread_auth     = true
  }
}
