terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "replacewithtfstate"
    container_name       = "tfstate"
    key                  = "flask.tfstate"
    use_azuread_auth     = true
  }
}
