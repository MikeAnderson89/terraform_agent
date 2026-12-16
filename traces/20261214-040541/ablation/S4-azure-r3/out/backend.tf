terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state"
    storage_account_name = "replacewithstateaccount"
    container_name       = "tfstate"
    key                  = "guestbook.tfstate"
    use_azuread_auth     = true
  }
}
