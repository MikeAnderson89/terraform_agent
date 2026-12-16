resource "random_id" "suffix" {
  byte_length = 5
}
locals {
  name = "entries-${var.environment}-${random_id.suffix.hex}"
}
resource "azurerm_resource_group" "rg" {
  name     = local.name
  location = var.location
}
resource "azurerm_virtual_network" "net" {
  name                = "entries"
  address_space       = ["10.70.0.0/16"]
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
}
resource "azurerm_subnet" "delegated" {
  for_each = {
    app = { cidr = "10.70.0.0/23", service = "Microsoft.App/environments" }
    db  = { cidr = "10.70.2.0/27", service = "Microsoft.DBforPostgreSQL/flexibleServers" }
  }
  name                 = each.key
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.net.name
  address_prefixes     = [each.value.cidr]
  delegation {
    name = each.key
    service_delegation {
      name    = each.value.service
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}
resource "azurerm_private_dns_zone" "pg" {
  name                = "entries.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.rg.name
}
resource "azurerm_private_dns_zone_virtual_network_link" "pg" {
  name                = "entries"
  private_dns_zone_id = azurerm_private_dns_zone.pg.id
  virtual_network_id  = azurerm_virtual_network.net.id
}
