output "app_hostname" {
  value = azurerm_container_app.web.ingress[0].fqdn
}

output "postgres_hostname" {
  value = azurerm_postgresql_flexible_server.db.fqdn
}
