resource "azurerm_container_app_environment" "env" {
  name                           = local.name
  location                       = var.location
  resource_group_name            = azurerm_resource_group.rg.name
  infrastructure_subnet_id       = azurerm_subnet.delegated["app"].id
  internal_load_balancer_enabled = true
  public_network_access          = "Disabled"
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}
resource "azurerm_private_dns_zone" "app" {
  name                = azurerm_container_app_environment.env.default_domain
  resource_group_name = azurerm_resource_group.rg.name
}
resource "azurerm_private_dns_zone_virtual_network_link" "app" {
  name                = "entries"
  private_dns_zone_id = azurerm_private_dns_zone.app.id
  virtual_network_id  = azurerm_virtual_network.net.id
}
resource "azurerm_private_dns_a_record" "app" {
  name                = "*"
  private_dns_zone_id = azurerm_private_dns_zone.app.id
  ttl                 = 300
  records             = [azurerm_container_app_environment.env.static_ip_address]
}
resource "azurerm_container_app" "api" {
  name                         = "entries-api"
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.rg.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  depends_on                   = [azurerm_role_assignment.reader]
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }
  secret {
    name                = "session-secret"
    identity            = azurerm_user_assigned_identity.app.id
    key_vault_secret_id = azurerm_key_vault_secret.session.versionless_id
  }
  secret {
    name                = "database-url"
    identity            = azurerm_user_assigned_identity.app.id
    key_vault_secret_id = azurerm_key_vault_secret.dsn.versionless_id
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
      name    = "api"
      image   = var.image
      cpu     = 0.25
      memory  = "0.5Gi"
      command = ["gunicorn"]
      args    = ["--bind", "0.0.0.0:8080", "app:app"]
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
