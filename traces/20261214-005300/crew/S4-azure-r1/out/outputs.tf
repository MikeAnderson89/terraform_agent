output "private_service_url" {
  value = "https://${azurerm_container_app.api.name}.${azurerm_container_app_environment.api.default_domain}"
}

output "postgres_hostname" {
  value = azurerm_postgresql_flexible_server.db.fqdn
}
