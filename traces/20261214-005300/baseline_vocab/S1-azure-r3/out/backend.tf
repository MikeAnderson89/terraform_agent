terraform {
  backend "azurerm" {
    storage_account_name = "replacetfstateaccount"
    container_name       = "tfstate"
    key                  = "flask-web/dev.tfstate"
    use_azuread_auth     = true
  }
}
