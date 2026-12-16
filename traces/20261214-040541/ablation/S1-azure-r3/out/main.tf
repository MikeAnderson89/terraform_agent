locals {
  name = "bakery-${var.environment}"
}

resource "azurerm_resource_group" "site" {
  name     = "rg-${local.name}"
  location = var.location
}

resource "azurerm_container_app_environment" "site" {
  name                = "cae-${local.name}"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name
}

resource "azurerm_user_assigned_identity" "site" {
  name                = "id-${local.name}"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name
}

resource "azurerm_container_app" "site" {
  name                         = local.name
  resource_group_name          = azurerm_resource_group.site.name
  container_app_environment_id = azurerm_container_app_environment.site.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.site.id]
  }

  template {
    container {
      name   = "web"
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
