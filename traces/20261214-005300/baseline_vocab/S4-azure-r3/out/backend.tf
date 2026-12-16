terraform {
  backend "azurerm" {
    resource_group_name  = "replace-state-rg"
    storage_account_name = "replacestatestorage"
    container_name       = "tfstate"
    use_azuread_auth     = true
    # Supply an environment-specific key during backend initialization.
  }
}
