data "azurerm_resource_group" "target" {
  name = var.resource_group_name
}

data "azurerm_client_config" "current" {}

locals {
  name     = "${var.prefix}-${var.environment}"
  group    = data.azurerm_resource_group.target.name
  location = data.azurerm_resource_group.target.location
}

resource "azurerm_user_assigned_identity" "web" {
  name                = "${local.name}-web"
  location            = local.location
  resource_group_name = local.group
}

resource "azurerm_key_vault" "app" {
  name                      = "${local.name}-kv"
  location                  = local.location
  resource_group_name       = local.group
  tenant_id                 = data.azurerm_client_config.current.tenant_id
  sku_name                  = "standard"
  purge_protection_enabled  = true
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

resource "azurerm_key_vault_secret" "app" {
  for_each         = toset(["session", "database"])
  name             = each.key
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.app_secrets[each.key]
  value_wo_version = var.credential_revision
}

resource "azurerm_postgresql_flexible_server" "db" {
  name                              = "${local.name}-pg"
  location                          = local.location
  resource_group_name               = local.group
  version                           = "16"
  sku_name                          = "B_Standard_B1ms"
  storage_mb                        = 32768
  administrator_login               = "guestbookadmin"
  administrator_password_wo         = var.admin_password
  administrator_password_wo_version = var.credential_revision
  backup_retention_days             = 7
  public_network_access_enabled     = false
  delegated_subnet_id               = var.postgres_subnet_id
  private_dns_zone_id               = var.postgres_dns_zone_id
}

resource "azurerm_container_app_environment" "app" {
  name                     = "${local.name}-env"
  location                 = local.location
  resource_group_name      = local.group
  infrastructure_subnet_id = var.app_subnet_id

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

resource "azurerm_container_app" "web" {
  name                         = "${local.name}-web"
  resource_group_name          = local.group
  container_app_environment_id = azurerm_container_app_environment.app.id
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }

  dynamic "secret" {
    for_each = azurerm_key_vault_secret.app
    content {
      name                = secret.key
      identity            = azurerm_user_assigned_identity.web.id
      key_vault_secret_id = secret.value.versionless_id
    }
  }

  template {
    container {
      name   = "guestbook"
      image  = var.image
      cpu    = 0.5
      memory = "1Gi"
      env {
        name        = "DATABASE_URL"
        secret_name = "database"
      }
      env {
        name        = "SESSION_SECRET"
        secret_name = "session"
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
}
