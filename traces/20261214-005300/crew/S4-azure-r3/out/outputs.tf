output "guestbook_url" {
  value = "https://${azurerm_container_app.guestbook.ingress[0].fqdn}"
}
output "postgres_host" {
  value = azurerm_postgresql_flexible_server.postgres.fqdn
}
