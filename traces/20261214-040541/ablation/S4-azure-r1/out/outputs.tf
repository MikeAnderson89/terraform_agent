output "web_url" {
  value = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}
output "ingress_private_ip" {
  value = azurerm_container_app_environment.app.static_ip_address
}
output "database_host" {
  value = azurerm_postgresql_flexible_server.db.fqdn
}
