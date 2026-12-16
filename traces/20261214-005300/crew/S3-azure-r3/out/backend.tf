terraform {
  backend "azurerm" {
    container_name   = "tfstate"
    key              = "notes.tfstate"
    use_azuread_auth = true
  }
}
