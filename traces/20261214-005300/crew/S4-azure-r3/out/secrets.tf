resource "azurerm_user_assigned_identity" "app" {
  name                = "${local.prefix}-app"
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
}
resource "azurerm_key_vault" "app" {
  name                       = "${local.prefix}-kv"
  location                   = azurerm_resource_group.app.location
  resource_group_name        = azurerm_resource_group.app.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = true
}
resource "azurerm_role_assignment" "writer" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}
resource "azurerm_role_assignment" "reader" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.app.principal_id
}
resource "azurerm_key_vault_secret" "session" {
  name             = "session-secret"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.session_secret
  value_wo_version = var.credential_revision
  depends_on       = [azurerm_role_assignment.writer]
}
resource "azurerm_key_vault_secret" "database" {
  name             = "database-url"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.database_url
  value_wo_version = var.credential_revision
  depends_on       = [azurerm_role_assignment.writer]
}
