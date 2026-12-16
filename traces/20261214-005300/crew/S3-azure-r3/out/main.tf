locals {
  name = "notes-${var.environment}"
}

resource "azurerm_resource_group" "notes" {
  name     = "rg-${local.name}"
  location = var.location
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "id-${local.name}"
  resource_group_name = azurerm_resource_group.notes.name
  location            = azurerm_resource_group.notes.location
}

resource "azurerm_storage_account" "notes" {
  name                            = "notes${substr(sha256(azurerm_resource_group.notes.id), 0, 18)}"
  resource_group_name             = azurerm_resource_group.notes.name
  location                        = azurerm_resource_group.notes.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  allow_nested_items_to_be_public = false
  min_tls_version                 = "TLS1_2"
  shared_access_key_enabled       = false
}

resource "azurerm_storage_table" "notes" {
  name               = "notes"
  storage_account_id = azurerm_storage_account.notes.id
}

resource "azurerm_role_assignment" "api_notes" {
  scope                = azurerm_storage_table.notes.resource_manager_id
  role_definition_name = "Storage Table Data Contributor"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_container_app_environment" "notes" {
  name                = "env-${local.name}"
  resource_group_name = azurerm_resource_group.notes.name
  location            = azurerm_resource_group.notes.location
}

resource "azurerm_container_app" "api" {
  name                         = local.name
  resource_group_name          = azurerm_resource_group.notes.name
  container_app_environment_id = azurerm_container_app_environment.notes.id
  revision_mode                = "Single"
  depends_on                   = [azurerm_role_assignment.api_notes]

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
        value = azurerm_storage_account.notes.primary_table_endpoint
      }
      env {
        name  = "TABLE_NAME"
        value = azurerm_storage_table.notes.name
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
