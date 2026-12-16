data "azurerm_resource_group" "app" {
  name = var.resource_group_name
}

locals {
  name       = "notes-${var.environment}"
  account_id = "${data.azurerm_resource_group.app.id}/providers/Microsoft.Storage/storageAccounts/${var.storage_account_name}"
}

resource "azurerm_storage_table" "notes" {
  name               = "notes${var.environment}"
  storage_account_id = local.account_id
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "${local.name}-api-id"
  resource_group_name = data.azurerm_resource_group.app.name
  location            = data.azurerm_resource_group.app.location
}

resource "azurerm_role_assignment" "notes_writer" {
  scope                = "${local.account_id}/tableServices/default/tables/${azurerm_storage_table.notes.name}"
  role_definition_name = "Storage Table Data Contributor"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
}

resource "azurerm_container_app_environment" "notes" {
  name                = "${local.name}-env"
  resource_group_name = data.azurerm_resource_group.app.name
  location            = data.azurerm_resource_group.app.location
}

resource "azurerm_container_app" "api" {
  name                         = "${local.name}-api"
  resource_group_name          = data.azurerm_resource_group.app.name
  container_app_environment_id = azurerm_container_app_environment.notes.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  template {
    container {
      name   = "api"
      image  = var.image
      cpu    = 0.25
      memory = "0.5Gi"
      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.api.client_id
      }
      env {
        name  = "TABLE_ENDPOINT"
        value = "https://${var.storage_account_name}.table.core.windows.net"
      }
      env {
        name  = "TABLE_NAME"
        value = azurerm_storage_table.notes.name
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
  depends_on = [azurerm_role_assignment.notes_writer]
}
