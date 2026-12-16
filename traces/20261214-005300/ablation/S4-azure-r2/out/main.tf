data "azurerm_client_config" "current" {}
data "azurerm_resource_group" "app" {
  name = var.resource_group_name
}
locals {
  rg       = data.azurerm_resource_group.app.name
  location = data.azurerm_resource_group.app.location
}

resource "azurerm_user_assigned_identity" "app" {
  name                = "${var.prefix}-app-id"
  resource_group_name = local.rg
  location            = local.location
}

resource "azurerm_key_vault" "app" {
  name                       = "${var.prefix}-kv"
  resource_group_name        = local.rg
  location                   = local.location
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
    tenant_id          = azurerm_user_assigned_identity.app.tenant_id
    object_id          = azurerm_user_assigned_identity.app.principal_id
    secret_permissions = ["Get"]
  }
}

resource "azurerm_postgresql_flexible_server" "db" {
  name                              = "${var.prefix}-pg"
  resource_group_name               = local.rg
  location                          = local.location
  version                           = "16"
  administrator_login               = "pgmanager"
  administrator_password_wo         = var.admin_password
  administrator_password_wo_version = var.rotation_version
  sku_name                          = "B_Standard_B1ms"
  storage_mb                        = 32768
  backup_retention_days             = 7
  delegated_subnet_id               = var.postgres_subnet_id
  private_dns_zone_id               = var.postgres_dns_zone_id
  public_network_access_enabled     = false
}

resource "azurerm_key_vault_secret" "database" {
  name             = "database-url"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = "postgresql://guestbook:${replace(urlencode(var.database_password), "+", "%20")}@${azurerm_postgresql_flexible_server.db.fqdn}/postgres?sslmode=verify-full&sslrootcert=/etc/ssl/certs/ca-certificates.crt"
  value_wo_version = var.rotation_version
}
resource "azurerm_key_vault_secret" "session" {
  name             = "session-secret"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.session_secret
  value_wo_version = var.rotation_version
}

resource "azurerm_container_app_environment" "app" {
  name                     = "${var.prefix}-env"
  resource_group_name      = local.rg
  location                 = local.location
  infrastructure_subnet_id = var.app_subnet_id
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

resource "azurerm_container_app" "app" {
  name                         = "${var.prefix}-app"
  resource_group_name          = local.rg
  container_app_environment_id = azurerm_container_app_environment.app.id
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }
  secret {
    name                = "session-secret"
    key_vault_secret_id = azurerm_key_vault_secret.session.versionless_id
    identity            = azurerm_user_assigned_identity.app.id
  }
  secret {
    name                = "database-url"
    key_vault_secret_id = azurerm_key_vault_secret.database.versionless_id
    identity            = azurerm_user_assigned_identity.app.id
  }
  ingress {
    external_enabled = false
    target_port      = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
  template {
    container {
      name   = "guestbook"
      image  = var.image
      cpu    = 0.25
      memory = "0.5Gi"
      env {
        name        = "DATABASE_URL"
        secret_name = "database-url"
      }
      env {
        name        = "SESSION_SECRET"
        secret_name = "session-secret"
      }
    }
  }
}
