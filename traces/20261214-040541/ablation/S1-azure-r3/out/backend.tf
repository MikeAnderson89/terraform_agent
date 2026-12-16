terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "replacewithstateaccount"
    container_name       = "tfstate"
    key                  = "bakery.tfstate"
    use_azuread_auth     = true
  }
}
