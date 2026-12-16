terraform {
  required_version = ">= 1.17.2, < 1.18.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.14.0, < 5.15.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.9.1, < 3.10.0"
    }
  }
}

provider "azurerm" {
  features {}
}
