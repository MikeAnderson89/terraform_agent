output "web_url" {
  description = "Public HTTPS endpoint of the active application."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "database_host" {
  description = "PostgreSQL hostname for administration from the private network."
  value       = azurerm_postgresql_flexible_server.app.fqdn
}

output "database_name" {
  value = azurerm_postgresql_flexible_server_database.app.name
}
