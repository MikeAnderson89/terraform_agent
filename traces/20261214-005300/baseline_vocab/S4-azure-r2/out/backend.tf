terraform {
  backend "azurerm" {
    resource_group_name  = "replace-state-resource-group"
    storage_account_name = "replacestatestateacct"
    container_name       = "tfstate"
    key                  = "flask/dev.tfstate"
    use_azuread_auth     = true
  }
}
