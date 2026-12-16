data "azurerm_resource_group" "target" {
  name = "rg-quote-${var.stage}"
}

resource "azurerm_container_app_environment" "api" {
  name                = "cae-quote-${var.stage}"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = data.azurerm_resource_group.target.location
}

resource "azurerm_user_assigned_identity" "api" {
  name                = "id-quote-${var.stage}"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = data.azurerm_resource_group.target.location
}

resource "azurerm_container_app" "api" {
  name                         = "ca-quote-${var.stage}"
  resource_group_name          = data.azurerm_resource_group.target.name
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
