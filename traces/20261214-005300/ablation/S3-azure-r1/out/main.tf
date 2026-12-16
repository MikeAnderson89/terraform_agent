data "azurerm_resource_group" "app" {
  name = var.resource_group_name
}

locals {
  name = "notes-${var.environment}"
}

resource "azurerm_container_app_environment" "app" {
  name                = "${local.name}-env"
  location            = data.azurerm_resource_group.app.location
  resource_group_name = data.azurerm_resource_group.app.name
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "${local.name}-api"
  location            = data.azurerm_resource_group.app.location
  resource_group_name = data.azurerm_resource_group.app.name
}

resource "azurerm_storage_account" "notes" {
  name                            = "notes${substr(sha256(lower(data.azurerm_resource_group.app.id)), 0, 12)}${var.environment}"
  location                        = data.azurerm_resource_group.app.location
  resource_group_name             = data.azurerm_resource_group.app.name
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false
}

resource "azurerm_storage_table" "notes" {
  name               = "Notes"
  storage_account_id = azurerm_storage_account.notes.id
}

resource "azurerm_role_assignment" "notes" {
  scope                = azurerm_storage_table.notes.resource_manager_id
  role_definition_name = "Storage Table Data Contributor"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_container_app" "api" {
  name                         = "${local.name}-api"
  resource_group_name          = data.azurerm_resource_group.app.name
  container_app_environment_id = azurerm_container_app_environment.app.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  ingress {
    external_enabled           = false
    allow_insecure_connections = false
    target_port                = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    container {
      name   = "api"
      image  = var.api_image
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.api.client_id
      }
      env {
        name  = "TABLE_ENDPOINT"
        value = azurerm_storage_account.notes.primary_table_endpoint
      }
      env {
        name  = "TABLE_NAME"
        value = azurerm_storage_table.notes.name
      }
    }
  }

  depends_on = [azurerm_role_assignment.notes]
}
