terraform {
  backend "azurerm" {
    resource_group_name  = "rg-state-placeholder"
    storage_account_name = "tfstateplaceholder"
    container_name       = "tfstate"
    key                  = "guestbook.tfstate"
    use_azuread_auth     = true
  }
}
