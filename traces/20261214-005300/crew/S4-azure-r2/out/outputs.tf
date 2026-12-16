output "private_url" {
  value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}
output "postgres_host" {
  value = azurerm_postgresql_flexible_server.pg.fqdn
}
