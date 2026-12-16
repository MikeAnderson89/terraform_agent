resource "azurerm_postgresql_flexible_server" "db" {
  name                          = "${local.base}-pg"
  resource_group_name           = azurerm_resource_group.app.name
  location                      = var.location
  version                       = "16"
  sku_name                      = "B_Standard_B1ms"
  storage_mb                    = 32768
  backup_retention_days         = 7
  administrator_login           = "gbadmin"
  administrator_password_wo     = var.admin_password
  administrator_password_wo_version = var.credential_revision
  delegated_subnet_id           = azurerm_subnet.db.id
  private_dns_zone_id           = azurerm_private_dns_zone.db.id
  public_network_access_enabled = false
  depends_on                    = [azurerm_private_dns_zone_virtual_network_link.db]
}
resource "azurerm_postgresql_flexible_server_database" "app" {
  name      = "guestbook"
  server_id = azurerm_postgresql_flexible_server.db.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
