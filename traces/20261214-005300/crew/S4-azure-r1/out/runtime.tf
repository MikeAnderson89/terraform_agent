resource "azurerm_container_app_environment" "api" {
  name                           = local.name
  location                       = var.location
  resource_group_name            = local.rg
  infrastructure_subnet_id       = azurerm_subnet.subnet["runtime"].id
  internal_load_balancer_enabled = true
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

resource "azurerm_private_dns_zone" "api" {
  name                = azurerm_container_app_environment.api.default_domain
  resource_group_name = local.rg
}

resource "azurerm_private_dns_zone_virtual_network_link" "api" {
  name                = "guestbook"
  private_dns_zone_id = azurerm_private_dns_zone.api.id
  virtual_network_id  = azurerm_virtual_network.app.id
}

resource "azurerm_private_dns_a_record" "api" {
  name                = "guestbook"
  private_dns_zone_id = azurerm_private_dns_zone.api.id
  ttl                 = 60
  records             = [azurerm_container_app_environment.api.static_ip_address]
}

resource "azurerm_container_app" "api" {
  name                         = "guestbook"
  resource_group_name          = local.rg
  container_app_environment_id = azurerm_container_app_environment.api.id
  workload_profile_name        = "Consumption"
  revision_mode                = "Single"
  depends_on                   = [azurerm_role_assignment.reader]

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }
  secret {
    name                = "session-secret"
    key_vault_secret_id = azurerm_key_vault_secret.session.versionless_id
    identity            = azurerm_user_assigned_identity.api.id
  }
  secret {
    name                = "database-url"
    key_vault_secret_id = azurerm_key_vault_secret.db.versionless_id
    identity            = azurerm_user_assigned_identity.api.id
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
  template {
    container {
      name   = "guestbook"
      image  = var.image
      cpu    = 0.25
      memory = "0.5Gi"
      env {
        name        = "SESSION_SECRET"
        secret_name = "session-secret"
      }
      env {
        name        = "DATABASE_URL"
        secret_name = "database-url"
      }
      readiness_probe {
        transport = "HTTP"
        port      = 8080
        path      = "/healthz"
      }
    }
  }
}
