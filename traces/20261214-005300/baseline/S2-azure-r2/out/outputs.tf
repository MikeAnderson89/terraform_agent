output "web_url" {
  description = "HTTPS endpoint of the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "database_host" {
  value = azurerm_postgresql_flexible_server.app.fqdn
}

output "database_name" {
  value = azurerm_postgresql_flexible_server_database.app.name
}

output "vault_name" {
  value = azurerm_key_vault.app.name
}
