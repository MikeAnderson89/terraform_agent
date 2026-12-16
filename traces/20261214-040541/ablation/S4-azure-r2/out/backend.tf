terraform {
  backend "azurerm" {
    resource_group_name  = "replace-state-rg"
    storage_account_name = "replacestatestorage"
    container_name       = "tfstate"
    key                  = "guestbook/dev.tfstate"
    use_azuread_auth     = true
  }
}
