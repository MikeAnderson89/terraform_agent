output "web_url" {
  description = "Stable HTTPS endpoint for the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "postgres_host" {
  description = "Private PostgreSQL endpoint for database administration."
  value       = azurerm_postgresql_flexible_server.app.fqdn
}

output "database_name" {
  value = azurerm_postgresql_flexible_server_database.app.name
}
