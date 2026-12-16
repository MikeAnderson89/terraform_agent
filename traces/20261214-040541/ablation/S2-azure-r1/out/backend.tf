terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "quoteterraformstate"
    container_name       = "tfstate"
    key                  = "quote/dev.tfstate"
    use_azuread_auth     = true
  }
}
