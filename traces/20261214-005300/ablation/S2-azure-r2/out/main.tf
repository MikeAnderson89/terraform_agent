data "azurerm_resource_group" "app" {
  name = "rg-quote-${var.stage}"
}

resource "azurerm_container_app_environment" "api" {
  name                = "cae-quote-${var.stage}"
  resource_group_name = data.azurerm_resource_group.app.name
  location            = data.azurerm_resource_group.app.location
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "id-quote-api-${var.stage}"
  resource_group_name = data.azurerm_resource_group.app.name
  location            = data.azurerm_resource_group.app.location
}

resource "azurerm_container_app" "api" {
  name                         = "ca-quote-${var.stage}"
  resource_group_name          = data.azurerm_resource_group.app.name
  container_app_environment_id = azurerm_container_app_environment.api.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  template {
    container {
      name    = "api"
      image   = var.container_image
      cpu     = 0.25
      memory  = "0.5Gi"
      command = ["gunicorn"]
      args    = ["--bind", "0.0.0.0:8080", "app:app"]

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
