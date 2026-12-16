resource "azurerm_user_assigned_identity" "api" {
  name                = "guestbook-api"
  location            = var.location
  resource_group_name = local.rg
}

resource "azurerm_key_vault" "app" {
  name                       = local.name
  location                   = var.location
  resource_group_name        = local.rg
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = true
}

resource "azurerm_role_assignment" "publisher" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_role_assignment" "reader" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
}

resource "azurerm_key_vault_secret" "session" {
  name             = "session-secret"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.session_secret
  value_wo_version = var.credential_revision
  depends_on       = [azurerm_role_assignment.publisher]
}

resource "azurerm_key_vault_secret" "db" {
  name         = "database-url"
  key_vault_id = azurerm_key_vault.app.id
  value_wo = format(
    "postgresql://guestbook:%s@%s:5432/%s?sslmode=verify-full",
    replace(urlencode(var.guestbook_password), "+", "%20"),
    azurerm_postgresql_flexible_server.db.fqdn,
    azurerm_postgresql_flexible_server_database.db.name
  )
  value_wo_version = var.credential_revision
  depends_on       = [azurerm_role_assignment.publisher]
}
