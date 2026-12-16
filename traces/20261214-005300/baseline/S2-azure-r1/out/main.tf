locals {
  prefix = "${var.namespace}-${var.environment}"
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "app" {
  name     = "${local.prefix}-rg"
  location = var.location
}

resource "azurerm_user_assigned_identity" "web" {
  name                = "${local.prefix}-web-id"
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
}

resource "azurerm_key_vault" "app" {
  name                      = "${local.prefix}-kv"
  location                  = azurerm_resource_group.app.location
  resource_group_name       = azurerm_resource_group.app.name
  tenant_id                 = data.azurerm_client_config.current.tenant_id
  sku_name                  = "standard"
  rbac_authorization_enabled = true
  purge_protection_enabled  = true
}

resource "azurerm_role_assignment" "read_database_url" {
  scope                = "${azurerm_key_vault.app.id}/secrets/database-url"
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.web.principal_id
  principal_type       = "ServicePrincipal"
}
