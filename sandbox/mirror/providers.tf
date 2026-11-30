# Providers baked into the sandbox. Deliberately absent: null, local,
# external, http (they run commands, touch the filesystem, or reach the network).
terraform {
  required_providers {
    google  = { source = "hashicorp/google", version = "8.10.0" }
    azurerm = { source = "hashicorp/azurerm", version = "5.14.0" }
    azuread = { source = "hashicorp/azuread", version = "3.10.0" }
    random  = { source = "hashicorp/random", version = "3.9.1" }
  }
}
