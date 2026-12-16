locals {
  name = "${var.namespace}-${var.environment}"
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "app" {
  name     = "${local.name}-rg"
  location = var.location
}

resource "azurerm_virtual_network" "app" {
  name                = "${local.name}-net"
  location            = var.location
  resource_group_name = azurerm_resource_group.app.name
  address_space       = ["10.62.0.0/16"]
}

resource "azurerm_subnet" "tier" {
  for_each = {
    runtime = { cidr = "10.62.0.0/23", service = "Microsoft.App/environments" }
    db      = { cidr = "10.62.2.0/27", service = "Microsoft.DBforPostgreSQL/flexibleServers" }
  }
  name                 = each.key
  resource_group_name  = azurerm_resource_group.app.name
  virtual_network_name = azurerm_virtual_network.app.name
  address_prefixes     = [each.value.cidr]
  delegation {
    name = each.key
    service_delegation {
      name    = each.value.service
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_private_dns_zone" "db" {
  name                = "${local.name}.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.app.name
}
resource "azurerm_private_dns_zone_virtual_network_link" "db" {
  name                = "database-link"
  private_dns_zone_id = azurerm_private_dns_zone.db.id
  virtual_network_id  = azurerm_virtual_network.app.id
}

resource "azurerm_postgresql_flexible_server" "db" {
  name                              = "${local.name}-pg"
  resource_group_name               = azurerm_resource_group.app.name
  location                          = var.location
  version                           = "16"
  sku_name                          = "B_Standard_B1ms"
  storage_mb                        = 32768
  administrator_login               = "gbadmin"
  administrator_password_wo         = var.admin_password
  administrator_password_wo_version = var.credential_version
  backup_retention_days             = 7
  public_network_access_enabled     = false
  delegated_subnet_id               = azurerm_subnet.tier["db"].id
  private_dns_zone_id               = azurerm_private_dns_zone.db.id
  depends_on                        = [azurerm_private_dns_zone_virtual_network_link.db]
}
resource "azurerm_postgresql_flexible_server_database" "app" {
  name      = "guestbook"
  server_id = azurerm_postgresql_flexible_server.db.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

resource "azurerm_user_assigned_identity" "web" {
  name                = "${local.name}-web"
  location            = var.location
  resource_group_name = azurerm_resource_group.app.name
}
resource "azurerm_key_vault" "app" {
  name                       = "${local.name}-kv"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.app.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = true
}
resource "azurerm_role_assignment" "read" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.web.principal_id
}
resource "azurerm_key_vault_secret" "session" {
  key_vault_id     = azurerm_key_vault.app.id
  name             = "session-secret"
  value_wo         = var.session_secret
  value_wo_version = var.credential_version
}
resource "azurerm_key_vault_secret" "db" {
  key_vault_id     = azurerm_key_vault.app.id
  name             = "database-url"
  value_wo         = "postgresql://guestbook:${replace(urlencode(var.app_password), "+", "%20")}@${azurerm_postgresql_flexible_server.db.fqdn}:5432/${azurerm_postgresql_flexible_server_database.app.name}?sslmode=verify-full&sslrootcert=system"
  value_wo_version = var.credential_version
}
