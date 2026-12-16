resource "azurerm_postgresql_flexible_server" "app" {
  administrator_login               = "bootstrap_admin"
  administrator_password_wo         = var.db_admin_password
  administrator_password_wo_version = var.credential_revision

  authentication {
    active_directory_auth_enabled = true
    password_auth_enabled         = true
    tenant_id                     = data.azurerm_client_config.current.tenant_id
  }
}
