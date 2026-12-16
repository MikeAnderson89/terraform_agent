data "azurerm_client_config" "current" {}
resource "azurerm_user_assigned_identity" "app" {
  name                = "entries-api"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
}
resource "azurerm_key_vault" "vault" {
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.rg.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = true
}
resource "azurerm_role_assignment" "writer" {
  scope                = azurerm_key_vault.vault.id
  principal_id         = data.azurerm_client_config.current.object_id
  role_definition_name = "Key Vault Secrets Officer"
}
resource "azurerm_role_assignment" "reader" {
  scope                = azurerm_key_vault.vault.id
  principal_id         = azurerm_user_assigned_identity.app.principal_id
  role_definition_name = "Key Vault Secrets User"
}
resource "azurerm_key_vault_secret" "session" {
  name             = "session-secret"
  key_vault_id     = azurerm_key_vault.vault.id
  value_wo         = var.session_key
  value_wo_version = var.secret_generation
  depends_on       = [azurerm_role_assignment.writer]
}
resource "azurerm_key_vault_secret" "dsn" {
  name             = "database-url"
  key_vault_id     = azurerm_key_vault.vault.id
  value_wo         = "postgresql://entries_api:${var.app_db_password}@${azurerm_postgresql_flexible_server.pg.fqdn}:5432/${azurerm_postgresql_flexible_server_database.entries.name}?sslmode=require"
  value_wo_version = var.secret_generation
  depends_on       = [azurerm_role_assignment.writer]
}
