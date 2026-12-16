output "web_url" {
  description = "HTTPS endpoint for the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "database_hostname" {
  description = "PostgreSQL hostname for schema bootstrap from a private network path."
  value       = azurerm_postgresql_flexible_server.db.fqdn
}

output "database_name" {
  value = azurerm_postgresql_flexible_server_database.app.name
}
