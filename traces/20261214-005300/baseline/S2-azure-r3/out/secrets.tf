resource "azurerm_key_vault" "app" {
  name                      = "kv-${local.prefix}-${local.suffix}"
  location                  = azurerm_resource_group.app.location
  resource_group_name       = azurerm_resource_group.app.name
  tenant_id                 = data.azurerm_client_config.current.tenant_id
  sku_name                  = "standard"
  purge_protection_enabled  = true
  rbac_authorization_enabled = true
}

resource "azurerm_role_assignment" "secret_writer" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_role_assignment" "web_secret_reader" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.web.principal_id
  principal_type       = "ServicePrincipal"
}

resource "random_password" "web_login" {
  length  = 40
  special = false
}

resource "azurerm_key_vault_secret" "database_url" {
  name         = "database-url"
  key_vault_id = azurerm_key_vault.app.id
  value        = "postgresql+psycopg2://flask_web:${random_password.web_login.result}@${azurerm_postgresql_flexible_server.app.fqdn}:5432/${azurerm_postgresql_flexible_server_database.app.name}?sslmode=verify-full&sslrootcert=/etc/ssl/certs/ca-certificates.crt"

  depends_on = [azurerm_role_assignment.secret_writer]
}
