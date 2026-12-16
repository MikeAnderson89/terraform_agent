output "web_url" {
  description = "Public HTTPS endpoint for the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "postgres_host" {
  description = "Server hostname for schema initialization from a private network path."
  value       = azurerm_postgresql_flexible_server.app.fqdn
}

output "database_name" {
  value = azurerm_postgresql_flexible_server_database.app.name
}
