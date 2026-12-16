terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "tfstateplaceholder"
    container_name       = "tfstate"
    use_azuread_auth     = true
  }
}
