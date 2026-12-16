resource "azurerm_resource_group" "api" {
  name     = "rg-quotes-${var.environment}"
  location = var.location
}

resource "azurerm_container_app_environment" "api" {
  name                = "cae-quotes-${var.environment}"
  location            = azurerm_resource_group.api.location
  resource_group_name = azurerm_resource_group.api.name
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "id-quotes-${var.environment}"
  location            = azurerm_resource_group.api.location
  resource_group_name = azurerm_resource_group.api.name
}

resource "azurerm_container_app" "api" {
  name                         = "ca-quotes-${var.environment}"
  resource_group_name          = azurerm_resource_group.api.name
  container_app_environment_id = azurerm_container_app_environment.api.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  template {
    max_replicas = 1
    container {
      name   = "api"
      image  = var.image
      cpu    = 0.25
      memory = "0.5Gi"
      env {
        name  = "PORT"
        value = "8080"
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
