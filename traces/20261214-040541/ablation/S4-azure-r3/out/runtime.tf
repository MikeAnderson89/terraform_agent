resource "azurerm_container_app_environment" "web" {
  name                     = local.name
  resource_group_name      = azurerm_resource_group.app.name
  location                 = azurerm_resource_group.app.location
  infrastructure_subnet_id = azurerm_subnet.app.id
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}
resource "azurerm_container_app" "web" {
  name                         = "${local.name}-web"
  resource_group_name          = azurerm_resource_group.app.name
  container_app_environment_id = azurerm_container_app_environment.web.id
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }
  secret {
    name                = "session-secret"
    key_vault_secret_id = azurerm_key_vault_secret.session.versionless_id
    identity            = azurerm_user_assigned_identity.web.id
  }
  secret {
    name                = "database-url"
    key_vault_secret_id = azurerm_key_vault_secret.database.versionless_id
    identity            = azurerm_user_assigned_identity.web.id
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
        name  = "PORT"
        value = "8080"
      }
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
  depends_on = [azurerm_role_assignment.reader, azurerm_postgresql_flexible_server_configuration.tls]
}
