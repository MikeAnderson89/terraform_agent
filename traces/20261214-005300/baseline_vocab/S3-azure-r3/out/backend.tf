terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "replacetfstateaccount"
    container_name       = "tfstate"
    key                  = "notes-api/dev.tfstate"
    use_azuread_auth     = true
  }
}
