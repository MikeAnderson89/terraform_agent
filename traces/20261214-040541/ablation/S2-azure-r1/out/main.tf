locals {
  name = "quote-${var.environment}"
}

resource "azurerm_resource_group" "api" {
  name     = "rg-${local.name}"
  location = var.location
}

resource "azurerm_container_app_environment" "api" {
  name                = "cae-${local.name}"
  resource_group_name = azurerm_resource_group.api.name
  location            = azurerm_resource_group.api.location
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "id-${local.name}"
  resource_group_name = azurerm_resource_group.api.name
  location            = azurerm_resource_group.api.location
}

resource "azurerm_container_app" "api" {
  name                         = local.name
  resource_group_name          = azurerm_resource_group.api.name
  container_app_environment_id = azurerm_container_app_environment.api.id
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
