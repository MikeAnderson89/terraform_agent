resource "azurerm_container_app_environment" "runtime" {
  name                           = "${local.prefix}-env"
  resource_group_name            = azurerm_resource_group.app.name
  location                       = azurerm_resource_group.app.location
  infrastructure_subnet_id       = azurerm_subnet.runtime.id
  internal_load_balancer_enabled = true
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}
resource "azurerm_private_dns_zone" "runtime" {
  name                = azurerm_container_app_environment.runtime.default_domain
  resource_group_name = azurerm_resource_group.app.name
}
resource "azurerm_private_dns_zone_virtual_network_link" "runtime" {
  name                = "runtime"
  private_dns_zone_id = azurerm_private_dns_zone.runtime.id
  virtual_network_id  = azurerm_virtual_network.app.id
}
resource "azurerm_private_dns_a_record" "runtime" {
  name                = "*"
  private_dns_zone_id = azurerm_private_dns_zone.runtime.id
  ttl                 = 60
  records             = [azurerm_container_app_environment.runtime.static_ip_address]
}
resource "azurerm_container_app" "guestbook" {
  name                         = "${local.prefix}-web"
  container_app_environment_id = azurerm_container_app_environment.runtime.id
  resource_group_name          = azurerm_resource_group.app.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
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
    key_vault_secret_id = azurerm_key_vault_secret.database.versionless_id
  }
  template {
    min_replicas = 1
    max_replicas = 1
    container {
      name   = "web"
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
  depends_on = [azurerm_role_assignment.reader, azurerm_postgresql_flexible_server_database.app, azurerm_postgresql_flexible_server_configuration.tls]
}
