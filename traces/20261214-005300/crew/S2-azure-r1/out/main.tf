resource "azurerm_resource_group" "api" {
  name     = "rg-quote-${var.environment}"
  location = var.location
}

resource "azurerm_container_app_environment" "api" {
  name                = "cae-quote-${var.environment}"
  location            = azurerm_resource_group.api.location
  resource_group_name = azurerm_resource_group.api.name
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "id-quote-${var.environment}"
  location            = azurerm_resource_group.api.location
  resource_group_name = azurerm_resource_group.api.name
}

resource "azurerm_container_app" "api" {
  name                         = "ca-quote-${var.environment}"
  resource_group_name          = azurerm_resource_group.api.name
  container_app_environment_id = azurerm_container_app_environment.api.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  template {
    container {
      name    = "quote"
      image   = var.image
      cpu     = 0.25
      memory  = "0.5Gi"
      command = ["python", "app.py"]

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
