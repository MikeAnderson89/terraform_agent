locals {
  name = "${var.prefix}-${var.environment}"
}
resource "azurerm_resource_group" "app" {
  name     = local.name
  location = var.location
}
resource "azurerm_virtual_network" "app" {
  name                = local.name
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  address_space       = ["10.40.0.0/16"]
}
resource "azurerm_subnet" "app" {
  name                 = "containers"
  resource_group_name  = azurerm_resource_group.app.name
  virtual_network_name = azurerm_virtual_network.app.name
  address_prefixes     = ["10.40.0.0/24"]
  delegation {
    name = "containers"
    service_delegation {
      name    = "Microsoft.App/environments"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}
resource "azurerm_subnet" "db" {
  name                 = "postgres"
  resource_group_name  = azurerm_resource_group.app.name
  virtual_network_name = azurerm_virtual_network.app.name
  address_prefixes     = ["10.40.1.0/24"]
  delegation {
    name = "postgres"
    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}
resource "azurerm_private_dns_zone" "db" {
  name                = "private.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.app.name
}
resource "azurerm_private_dns_zone_virtual_network_link" "db" {
  name               = local.name
  private_dns_zone_id = azurerm_private_dns_zone.db.id
  virtual_network_id = azurerm_virtual_network.app.id
}
