resource "azurerm_postgresql_flexible_server" "db" {
  name                              = "${local.name}-pg"
  location                          = azurerm_resource_group.app.location
  resource_group_name               = azurerm_resource_group.app.name
  version                           = "16"
  administrator_login               = "dbadmin"
  administrator_password_wo         = var.admin_password
  administrator_password_wo_version = var.credential_version
  sku_name                          = "B_Standard_B1ms"
  storage_mb                        = 32768
  backup_retention_days             = 7
  public_network_access_enabled     = false
  delegated_subnet_id               = azurerm_subnet.db.id
  private_dns_zone_id               = azurerm_private_dns_zone.db.id
  depends_on                        = [azurerm_private_dns_zone_virtual_network_link.db]
}
resource "azurerm_postgresql_flexible_server_configuration" "tls" {
  name      = "require_secure_transport"
  server_id = azurerm_postgresql_flexible_server.db.id
  value     = "ON"
}
resource "azurerm_postgresql_flexible_server_database" "app" {
  name      = "guestbook"
  server_id = azurerm_postgresql_flexible_server.db.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
