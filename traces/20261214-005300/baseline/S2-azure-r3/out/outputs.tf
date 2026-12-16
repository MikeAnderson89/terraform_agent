output "web_url" {
  description = "HTTPS entry point of the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "postgres_host" {
  description = "Privately reachable PostgreSQL hostname."
  value       = azurerm_postgresql_flexible_server.app.fqdn
}

output "vault_name" {
  description = "Vault holding the web service database URL."
  value       = azurerm_key_vault.app.name
}
