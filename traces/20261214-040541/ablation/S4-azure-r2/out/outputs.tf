output "app_url" {
  value = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}
output "postgres_host" {
  value = azurerm_postgresql_flexible_server.db.fqdn
}
