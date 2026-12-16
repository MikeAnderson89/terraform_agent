data "azurerm_client_config" "current" {}

locals {
  name = "notes-api-${var.environment}"
  # Cosmos account DNS names are global. Keep the name stable across deployments.
  account_suffix = substr(sha256("${data.azurerm_client_config.current.subscription_id}/${local.name}"), 0, 12)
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

resource "azurerm_cosmosdb_account" "notes" {
  name                  = "${local.name}-${local.account_suffix}"
  resource_group_name   = azurerm_resource_group.notes.name
  location              = azurerm_resource_group.notes.location
  offer_type            = "Standard"
  kind                  = "GlobalDocumentDB"
  local_authentication_disabled = true

  capabilities {
    name = "EnableServerless"
  }

  consistency_policy {
    consistency_level = "Session"
  }

  geo_location {
    location          = azurerm_resource_group.notes.location
    failover_priority = 0
  }
}

resource "azurerm_cosmosdb_sql_database" "notes" {
  name                = "notesdb"
  resource_group_name = azurerm_resource_group.notes.name
  account_name        = azurerm_cosmosdb_account.notes.name
}

resource "azurerm_cosmosdb_sql_container" "notes" {
  name                = "notes"
  resource_group_name = azurerm_resource_group.notes.name
  account_name        = azurerm_cosmosdb_account.notes.name
  database_name       = azurerm_cosmosdb_sql_database.notes.name
  partition_key_paths = ["/id"]
}

resource "azurerm_cosmosdb_sql_role_assignment" "api_notes" {
  resource_group_name = azurerm_resource_group.notes.name
  account_name        = azurerm_cosmosdb_account.notes.name
  principal_id        = azurerm_user_assigned_identity.api.principal_id
  # Cosmos DB Built-in Data Contributor (data plane only).
  role_definition_id = "${azurerm_cosmosdb_account.notes.id}/sqlRoleDefinitions/00000000-0000-0000-0000-000000000002"
  scope              = "${azurerm_cosmosdb_account.notes.id}/dbs/${azurerm_cosmosdb_sql_database.notes.name}/colls/${azurerm_cosmosdb_sql_container.notes.name}"
}

resource "azurerm_container_app_environment" "notes" {
  name                = "cae-${local.name}"
  resource_group_name = azurerm_resource_group.notes.name
  location            = azurerm_resource_group.notes.location
}

resource "azurerm_container_app" "api" {
  name                         = local.name
  resource_group_name          = azurerm_resource_group.notes.name
  container_app_environment_id = azurerm_container_app_environment.notes.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  template {
    container {
      name   = "api"
      image  = var.app_image
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name  = "PORT"
        value = tostring(var.port)
      }

      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.api.client_id
      }

      env {
        name  = "COSMOS_ENDPOINT"
        value = azurerm_cosmosdb_account.notes.endpoint
      }

      env {
        name  = "COSMOS_DATABASE"
        value = azurerm_cosmosdb_sql_database.notes.name
      }

      env {
        name  = "COSMOS_CONTAINER"
        value = azurerm_cosmosdb_sql_container.notes.name
      }
    }
  }

  ingress {
    external_enabled           = true
    allow_insecure_connections = false
    target_port                = var.port

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  depends_on = [azurerm_cosmosdb_sql_role_assignment.api_notes]
}
