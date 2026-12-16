data "azurerm_resource_group" "site" {
  name = "rg-bakery-${var.stage}"
}

resource "azurerm_container_app_environment" "site" {
  name                = "cae-bakery-${var.stage}"
  location            = data.azurerm_resource_group.site.location
  resource_group_name = data.azurerm_resource_group.site.name
}

resource "azurerm_user_assigned_identity" "web" {
  name                = "id-bakery-web-${var.stage}"
  location            = data.azurerm_resource_group.site.location
  resource_group_name = data.azurerm_resource_group.site.name
}

resource "azurerm_container_app" "web" {
  name                         = "bakery-web-${var.stage}"
  resource_group_name          = data.azurerm_resource_group.site.name
  container_app_environment_id = azurerm_container_app_environment.site.id
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }

  template {
    min_replicas = 1
    max_replicas = 3
    container {
      name    = "web"
      image   = var.image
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
