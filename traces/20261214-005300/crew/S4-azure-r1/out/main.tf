data "azurerm_client_config" "current" {}

locals {
  name = "gb-${var.environment}-${substr(sha256(data.azurerm_client_config.current.subscription_id), 0, 10)}"
  rg   = azurerm_resource_group.app.name
}

resource "azurerm_resource_group" "app" {
  name     = local.name
  location = var.location
}

resource "azurerm_virtual_network" "app" {
  name                = "guestbook"
  location            = var.location
  resource_group_name = local.rg
  address_space       = ["10.76.0.0/16"]
}

resource "azurerm_subnet" "subnet" {
  for_each = {
    runtime  = ["10.76.0.0/23", "Microsoft.App/environments"]
    postgres = ["10.76.2.0/27", "Microsoft.DBforPostgreSQL/flexibleServers"]
  }
  name                 = each.key
  resource_group_name  = local.rg
  virtual_network_name = azurerm_virtual_network.app.name
  address_prefixes     = [each.value[0]]
  delegation {
    name = each.key
    service_delegation {
      name    = each.value[1]
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_private_dns_zone" "db" {
  name                = "${local.name}.private.postgres.database.azure.com"
  resource_group_name = local.rg
}

resource "azurerm_private_dns_zone_virtual_network_link" "db" {
  name                = "guestbook"
  private_dns_zone_id = azurerm_private_dns_zone.db.id
  virtual_network_id  = azurerm_virtual_network.app.id
}

resource "azurerm_postgresql_flexible_server" "db" {
  name                             = local.name
  location                         = var.location
  resource_group_name              = local.rg
  version                          = "16"
  sku_name                         = "B_Standard_B1ms"
  storage_mb                       = 32768
  backup_retention_days            = 7
  public_network_access_enabled    = false
  private_dns_zone_id              = azurerm_private_dns_zone.db.id
  delegated_subnet_id              = azurerm_subnet.subnet["postgres"].id
  administrator_login              = "gbadmin"
  administrator_password_wo        = var.admin_password
  administrator_password_wo_version = var.credential_revision
  depends_on                       = [azurerm_private_dns_zone_virtual_network_link.db]
}

resource "azurerm_postgresql_flexible_server_database" "db" {
  name      = "guestbook"
  server_id = azurerm_postgresql_flexible_server.db.id
}
