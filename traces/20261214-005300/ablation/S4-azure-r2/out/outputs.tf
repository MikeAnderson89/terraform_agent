output "app_fqdn" { value = azurerm_container_app.app.ingress[0].fqdn }
output "postgres_fqdn" { value = azurerm_postgresql_flexible_server.db.fqdn }
