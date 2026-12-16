output "url" {
  description = "HTTPS endpoint of the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "database_host" {
  description = "PostgreSQL hostname reachable from the application network."
  value       = azurerm_postgresql_flexible_server.app.fqdn
}

output "vault_name" {
  description = "Vault containing the database-url secret."
  value       = azurerm_key_vault.web.name
}
