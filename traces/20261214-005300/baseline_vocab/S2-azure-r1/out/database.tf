resource "azurerm_postgresql_flexible_server" "app" {
  name                          = "${local.prefix}-pg"
  resource_group_name           = azurerm_resource_group.app.name
  location                      = azurerm_resource_group.app.location
  version                       = "16"
  sku_name                      = "B_Standard_B1ms"
  storage_mb                    = 32768
  backup_retention_days         = 7
  public_network_access_enabled = false
  delegated_subnet_id           = azurerm_subnet.postgres.id
  private_dns_zone_id           = azurerm_private_dns_zone.postgres.id
  administrator_login           = "pgbootstrap"
  administrator_password        = random_password.bootstrap.result

  authentication {
    active_directory_auth_enabled = true
    password_auth_enabled         = true
    tenant_id                     = data.azurerm_client_config.current.tenant_id
  }

  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgres]
}

resource "random_password" "bootstrap" {
  length  = 40
  special = false
}

resource "azurerm_postgresql_flexible_server_active_directory_administrator" "operators" {
  server_name         = azurerm_postgresql_flexible_server.app.name
  resource_group_name = azurerm_resource_group.app.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  object_id           = var.db_admin_group_id
  principal_name      = var.db_admin_group_name
  principal_type      = "Group"
}

resource "azurerm_postgresql_flexible_server_database" "app" {
  name      = "app"
  server_id = azurerm_postgresql_flexible_server.app.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
