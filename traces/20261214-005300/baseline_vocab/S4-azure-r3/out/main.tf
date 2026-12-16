data "azurerm_client_config" "deployment" {}

locals {
  prefix = "${var.namespace}-${var.environment}"
}

resource "azurerm_resource_group" "app" {
  name     = "${local.prefix}-rg"
  location = var.location
}

resource "azurerm_user_assigned_identity" "web" {
  name                = "${local.prefix}-web"
  resource_group_name = azurerm_resource_group.app.name
  location            = azurerm_resource_group.app.location
}

resource "azurerm_container_app_environment" "app" {
  name                     = "${local.prefix}-env"
  resource_group_name      = azurerm_resource_group.app.name
  location                 = azurerm_resource_group.app.location
  infrastructure_subnet_id = azurerm_subnet.runtime.id

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

resource "azurerm_container_app" "web" {
  name                         = "${local.prefix}-api"
  container_app_environment_id = azurerm_container_app_environment.app.id
  resource_group_name          = azurerm_resource_group.app.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }

  secret {
    name                = "database-url"
    key_vault_secret_id = azurerm_key_vault_secret.database_url.versionless_id
    identity            = azurerm_user_assigned_identity.web.id
  }

  template {
    min_replicas = 1
    max_replicas = 1

    container {
      name    = "web"
      image   = var.app_image
      command = ["gunicorn"]
      args    = ["--bind", "0.0.0.0:8080", "app:app"]
      cpu     = 0.25
      memory  = "0.5Gi"

      env {
        name        = var.database_url_env
        secret_name = "database-url"
      }
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 8080
    transport                  = "http"
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  depends_on = [azurerm_role_assignment.web_secret_reader]
}
