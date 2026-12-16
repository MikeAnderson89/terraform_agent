output "app_fqdn" {
  value = azurerm_container_app.web.ingress[0].fqdn
}

output "database_host" {
  value = azurerm_postgresql_flexible_server.db.fqdn
}
