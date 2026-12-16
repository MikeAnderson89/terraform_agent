resource "azurerm_postgresql_flexible_server" "pg" {
  name                           = local.name
  resource_group_name            = azurerm_resource_group.rg.name
  location                       = var.location
  version                        = "16"
  sku_name                       = "B_Standard_B1ms"
  storage_mb                     = 32768
  backup_retention_days          = 7
  administrator_login            = "entriesadmin"
  administrator_password_wo      = var.admin_password
  administrator_password_wo_version = var.secret_generation
  public_network_access_enabled  = false
  delegated_subnet_id            = azurerm_subnet.delegated["db"].id
  private_dns_zone_id            = azurerm_private_dns_zone.pg.id
  depends_on                     = [azurerm_private_dns_zone_virtual_network_link.pg]
}
resource "azurerm_postgresql_flexible_server_database" "entries" {
  name      = "entries"
  server_id = azurerm_postgresql_flexible_server.pg.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
