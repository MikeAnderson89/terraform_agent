locals {
  name = "bakery-${var.environment}"
}

data "azurerm_resource_group" "site" {
  name = "rg-${local.name}"
}

resource "azurerm_container_app_environment" "site" {
  name                = "cae-${local.name}"
  resource_group_name = data.azurerm_resource_group.site.name
  location            = data.azurerm_resource_group.site.location
}

resource "azurerm_user_assigned_identity" "web" {
  name                = "id-${local.name}-web"
  resource_group_name = data.azurerm_resource_group.site.name
  location            = data.azurerm_resource_group.site.location
}

resource "azurerm_container_app" "web" {
  name                         = "ca-${local.name}"
  resource_group_name          = data.azurerm_resource_group.site.name
  container_app_environment_id = azurerm_container_app_environment.site.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }

  template {
    container {
      name   = "web"
      image  = var.image
      cpu    = 0.25
      memory = "0.5Gi"

      readiness_probe {
        transport = "HTTP"
        port      = 8080
        path      = "/healthz"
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
