resource "azurerm_key_vault" "app" {
  name                      = "${local.prefix}-kv"
  resource_group_name       = azurerm_resource_group.app.name
  location                  = azurerm_resource_group.app.location
  tenant_id                 = data.azurerm_client_config.deployment.tenant_id
  sku_name                  = "standard"
  purge_protection_enabled  = true
  soft_delete_retention_days = 90
  rbac_authorization_enabled = true
}

resource "azurerm_role_assignment" "deployment_secret_writer" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.deployment.object_id
}

resource "azurerm_key_vault_secret" "database_url" {
  name             = "database-url"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = "postgresql://webapp:${var.app_db_password}@${azurerm_postgresql_flexible_server.app.fqdn}:5432/${azurerm_postgresql_flexible_server_database.app.name}?sslmode=verify-full"
  value_wo_version = var.app_db_password_version

  depends_on = [azurerm_role_assignment.deployment_secret_writer]
}

resource "azurerm_role_assignment" "web_secret_reader" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.web.principal_id
  principal_type       = "ServicePrincipal"
}
