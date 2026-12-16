data "azurerm_client_config" "current" {}
resource "azurerm_key_vault" "app" {
  name                       = "${local.name}-kv"
  location                   = azurerm_resource_group.app.location
  resource_group_name        = azurerm_resource_group.app.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = true
}
resource "azurerm_key_vault_secret" "session" {
  name             = "session-secret"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.session_secret
  value_wo_version = var.credential_version
}
resource "azurerm_key_vault_secret" "database" {
  name             = "database-url"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = "postgresql://guestbook:${replace(urlencode(var.guestbook_password), "+", "%20")}@${azurerm_postgresql_flexible_server.db.fqdn}:5432/${azurerm_postgresql_flexible_server_database.app.name}?sslmode=verify-full&sslrootcert=%2Fetc%2Fssl%2Fcerts%2Fca-certificates.crt"
  value_wo_version = var.credential_version
}
resource "azurerm_user_assigned_identity" "web" {
  name                = "${local.name}-web"
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
}
resource "azurerm_role_assignment" "reader" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.web.principal_id
}
