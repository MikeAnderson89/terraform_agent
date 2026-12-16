data "azurerm_client_config" "current" {}
resource "azurerm_user_assigned_identity" "web" {
  name                = "${local.base}-web"
  resource_group_name = azurerm_resource_group.app.name
  location            = var.location
}
resource "azurerm_key_vault" "app" {
  name                       = "${local.base}-kv"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.app.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = false
  access_policy {
    tenant_id          = data.azurerm_client_config.current.tenant_id
    object_id          = data.azurerm_client_config.current.object_id
    secret_permissions = ["Get", "Set", "Delete", "Recover"]
  }
  access_policy {
    tenant_id          = azurerm_user_assigned_identity.web.tenant_id
    object_id          = azurerm_user_assigned_identity.web.principal_id
    secret_permissions = ["Get"]
  }
}
resource "azurerm_key_vault_secret" "session" {
  name             = "session-secret"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.session_secret
  value_wo_version = var.credential_revision
}
resource "azurerm_key_vault_secret" "db" {
  name             = "database-url"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = "postgresql://guestbook_app:${replace(urlencode(var.app_password), "+", "%20")}@${azurerm_postgresql_flexible_server.db.fqdn}:5432/${azurerm_postgresql_flexible_server_database.app.name}?sslmode=require"
  value_wo_version = var.credential_revision
}
