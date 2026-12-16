locals {
  prefix = "notes-${var.environment}"
}

resource "azurerm_resource_group" "notes" {
  name     = "rg-${local.prefix}"
  location = var.location
}

resource "azurerm_storage_account" "notes" {
  name                            = "notes${substr(sha256(azurerm_resource_group.notes.id), 0, 18)}"
  resource_group_name             = azurerm_resource_group.notes.name
  location                        = azurerm_resource_group.notes.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  account_kind                    = "StorageV2"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false
}

resource "azurerm_storage_table" "notes" {
  name               = "notes"
  storage_account_id = azurerm_storage_account.notes.id
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "id-${local.prefix}-api"
  resource_group_name = azurerm_resource_group.notes.name
  location            = azurerm_resource_group.notes.location
}

resource "azurerm_role_assignment" "notes_data" {
  scope                = "${azurerm_storage_account.notes.id}/tableServices/default/tables/${azurerm_storage_table.notes.name}"
  role_definition_name = "Storage Table Data Contributor"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
}

resource "azurerm_container_app_environment" "notes" {
  name                = "env-${local.prefix}"
  resource_group_name = azurerm_resource_group.notes.name
  location            = azurerm_resource_group.notes.location
}

resource "azurerm_container_app" "api" {
  name                         = "${local.prefix}-api"
  resource_group_name          = azurerm_resource_group.notes.name
  container_app_environment_id = azurerm_container_app_environment.notes.id
  revision_mode                = "Single"
  depends_on                   = [azurerm_role_assignment.notes_data]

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
        name  = "PORT"
        value = "8080"
      }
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

  ingress {
    external_enabled = true
    target_port      = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
}
