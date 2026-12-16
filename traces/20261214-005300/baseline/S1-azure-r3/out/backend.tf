terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "replacewithstateaccount"
    container_name       = "tfstate"
    key                  = "flask/dev.tfstate"
    use_azuread_auth     = true
  }
}
