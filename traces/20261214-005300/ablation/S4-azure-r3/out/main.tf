data "azurerm_client_config" "current" {}

data "azurerm_resource_group" "app" {
  name = var.resource_group_name
}

locals {
  name     = "${var.prefix}-${var.environment}"
  group    = data.azurerm_resource_group.app.name
  location = data.azurerm_resource_group.app.location
  tenant   = data.azurerm_client_config.current.tenant_id
}

resource "azurerm_user_assigned_identity" "web" {
  name                = "${local.name}-web"
  location            = local.location
  resource_group_name = local.group
}

resource "azurerm_key_vault" "app" {
  name                       = "${local.name}-kv"
  location                   = local.location
  resource_group_name        = local.group
  tenant_id                  = local.tenant
  sku_name                   = "standard"
  purge_protection_enabled   = true
  rbac_authorization_enabled = false

  access_policy {
    tenant_id          = local.tenant
    object_id          = data.azurerm_client_config.current.object_id
    secret_permissions = ["Get", "Set", "Delete", "Recover"]
  }
  access_policy {
    tenant_id          = local.tenant
    object_id          = azurerm_user_assigned_identity.web.principal_id
    secret_permissions = ["Get"]
  }
}

resource "azurerm_postgresql_flexible_server" "db" {
  name                              = "${local.name}-pg"
  resource_group_name               = local.group
  location                          = local.location
  version                           = "16"
  sku_name                          = "B_Standard_B1ms"
  storage_mb                        = 32768
  administrator_login               = "gbadmin"
  administrator_password_wo         = var.admin_password
  administrator_password_wo_version = var.rotation_version
  public_network_access_enabled     = false
  delegated_subnet_id               = var.db_subnet_id
  private_dns_zone_id               = var.private_dns_zone_id
  backup_retention_days             = 7
}

locals {
  database_url = "postgresql://guestbook:${replace(urlencode(var.runtime_password), "+", "%20")}@${azurerm_postgresql_flexible_server.db.fqdn}:5432/postgres?sslmode=verify-full&sslrootcert=/etc/ssl/certs/ca-certificates.crt"
}

resource "azurerm_key_vault_secret" "app" {
  for_each         = toset(["database-url", "session-secret"])
  name             = each.key
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = each.key == "database-url" ? local.database_url : var.session_secret
  value_wo_version = var.rotation_version
}

resource "azurerm_container_app_environment" "app" {
  name                           = "${local.name}-env"
  location                       = local.location
  resource_group_name            = local.group
  infrastructure_subnet_id       = var.app_subnet_id
  internal_load_balancer_enabled = true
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
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }
  dynamic "secret" {
    for_each = azurerm_key_vault_secret.app
    content {
      name                = secret.key
      key_vault_secret_id = secret.value.versionless_id
      identity            = azurerm_user_assigned_identity.web.id
    }
  }
  template {
    container {
      name   = "web"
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
  ingress {
    external_enabled           = true
    allow_insecure_connections = false
    target_port                = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
}
