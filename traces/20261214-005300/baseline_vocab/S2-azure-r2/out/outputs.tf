output "web_url" {
  value = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "database_host" {
  value = azurerm_postgresql_flexible_server.app.fqdn
}

output "database_name" {
  value = azurerm_postgresql_flexible_server_database.app.name
}
